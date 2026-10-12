import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _protocolVersion = '2025-06-18';

// Local resource URIs are owned by this server. Upstream resources are
// re-published under a per-upstream namespaced scheme so two upstreams can
// expose the same public URI without colliding, and every published URI can be
// mapped back to exactly one upstream `resources/read` request.
const _localResourceScheme = 'flutter-design';
const _upstreamResourceSchemePrefix = 'flutter-design+';

void main(List<String> args) async {
  final projectRoot =
      _argValue(args, '--project-root') ?? Directory.current.path;
  final server = FlutterDesignMcpServer(projectRoot);
  await server.run();
}

String? _argValue(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index < 0 || index + 1 >= args.length) return null;
  return args[index + 1];
}

class FlutterDesignMcpServer {
  FlutterDesignMcpServer(this.projectRoot);

  final String projectRoot;
  final Map<String, UpstreamServer> upstreams = {};
  final Map<String, ToolRoute> toolRoutes = {};
  final Map<String, dynamic> clientCapabilities = {};
  final Map<String, Completer<Map<String, dynamic>>> serverRequests = {};
  final List<Map<String, dynamic>> consumerRoots = [];
  int serverRequestSequence = 1;
  late final Map<String, dynamic> config;
  late final Map<String, dynamic> executeSchema;

  Future<void> run() async {
    await _loadConfig();
    stdout.encoding = utf8;
    await for (final line
        in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.trim().isEmpty) continue;
      Map<String, dynamic> request;
      try {
        request = jsonDecode(line) as Map<String, dynamic>;
      } catch (_) {
        _write(_error(null, -32700, 'Parse error'));
        continue;
      }
      // Server-to-client requests (roots/list) are answered with a plain
      // response object: an id and no method.
      if (request['method'] == null) {
        _handleResponse(request);
        continue;
      }
      // Process incoming client requests asynchronously so long-running tool
      // calls never block reading incoming client responses or notifications.
      unawaited(() async {
        final response = await _handle(request);
        if (response != null) {
          _write(response);
        }
      }());
    }
    for (final upstream in upstreams.values) {
      await upstream.stop();
    }
  }

  Future<void> _loadConfig() async {
    final configFile = File(
      '$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}flutter-design-mcp-upstreams.json',
    );
    config =
        jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;

    final contractFile = File(
      '$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}flutter-design-contract.json',
    );
    final contract =
        jsonDecode(await contractFile.readAsString()) as Map<String, dynamic>;
    executeSchema = <String, dynamic>{
      'type': 'object',
      'required': ['action'],
      'properties': contract['properties'],
      'additionalProperties': false,
    };

    final sdkRoot =
        (config['sdkRoot'] as String?) ??
        r'D:\vibecoding\sdk\flutterdesign-mcp';
    for (final raw in (config['upstreams'] as List<dynamic>? ?? const [])) {
      final item = raw as Map<String, dynamic>;
      if (item['enabled'] != true) continue;
      final spec = UpstreamSpec.fromJson(item, sdkRoot);
      upstreams[spec.id] = UpstreamServer(spec, getRoots: () => consumerRoots);
    }
  }

  Future<Map<String, dynamic>?> _handle(Map<String, dynamic> request) async {
    final id = request['id'];
    final method = request['method']?.toString();
    if (request['jsonrpc'] != '2.0' || method == null || method.isEmpty) {
      return _error(id, -32600, 'Invalid Request');
    }

    switch (method) {
      case 'initialize':
        final initializeParams =
            (request['params'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
        clientCapabilities
          ..clear()
          ..addAll(
            (initializeParams['capabilities'] as Map?)
                    ?.cast<String, dynamic>() ??
                <String, dynamic>{},
          );
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {
            'protocolVersion': _protocolVersion,
            'capabilities': {
              'tools': {'listChanged': true},
              'resources': {'subscribe': false, 'listChanged': true},
            },
            'serverInfo': {
              'name': 'flutter-design',
              'version': config['serverVersion'] ?? '2.1.0',
            },
            'instructions':
                'FlutterDesign unified MCP. Local automation tools, local flutter-design:// resources, and consumer roots are always available; official and third-party Flutter MCP tools and resources are exposed under flutter_design.<prefix>.<tool> and flutter-design+<prefix>://<encoded-upstream-uri> when their local upstream server is available.',
          },
        };
      case 'notifications/initialized':
        unawaited(_syncRoots());
        return null;
      case 'ping':
        return {'jsonrpc': '2.0', 'id': id, 'result': <String, dynamic>{}};
      case 'tools/list':
        final tools = await _listTools();
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {'tools': tools},
        };
      case 'tools/call':
        final params =
            (request['params'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
        return _callTool(id, params);
      case 'resources/list':
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {'resources': await _listResources()},
        };
      case 'resources/templates/list':
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {'resourceTemplates': await _listResourceTemplates()},
        };
      case 'resources/read':
        final params =
            (request['params'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
        return _readResource(id, params['uri']?.toString());
      case 'notifications/roots/list_changed':
        unawaited(_syncRoots());
        return null;
      default:
        return _error(id, -32601, 'Method not found');
    }
  }

  List<Map<String, dynamic>> _ownedTools() => <Map<String, dynamic>>[
    {
      'name': 'flutter_design.execute',
      'title': 'Execute FlutterDesign action',
      'description':
          'Runs the existing versioned FlutterDesign CLI/MCP automation contract.',
      'inputSchema': executeSchema,
    },
    {
      'name': 'flutter_design.capabilities',
      'title': 'Get FlutterDesign capabilities',
      'description':
          'Returns the existing FlutterDesign automation capabilities.',
      'inputSchema': _emptySchema,
    },
    {
      'name': 'flutter_design.upstreams',
      'title': 'Inspect unified Flutter MCP upstreams',
      'description':
          'Shows official and third-party Flutter MCP availability, tool counts, repositories, and local commands.',
      'inputSchema': _emptySchema,
    },
    {
      'name': 'flutter_design.refresh',
      'title': 'Refresh unified Flutter MCP upstreams',
      'description':
          'Restarts upstream MCP processes and refreshes their tool catalogs.',
      'inputSchema': _emptySchema,
    },
    {
      'name': 'flutter_design.sync_upstreams',
      'title': 'Install or update Flutter MCP upstreams',
      'description':
          'Clones or fast-forwards supported third-party Flutter MCP servers under D:\\vibecoding\\sdk and compiles their local executables.',
      'inputSchema': {
        'type': 'object',
        'properties': {
          'target': {
            'type': 'string',
            'enum': ['All', 'Toolkit', 'Devtools'],
            'default': 'All',
          },
        },
        'additionalProperties': false,
      },
    },
    {
      'name': 'flutter_design.components',
      'title': 'List FlutterDesign app-owned components',
      'description':
          'Returns the component index version, selection policy, replaced standard controls, and app-owned component names without running the CLI.',
      'inputSchema': _emptySchema,
    },
    {
      'name': 'flutter_design.reference_links',
      'title': 'List FlutterDesign reference repositories',
      'description':
          'Returns the upstream Flutter MCP repositories and implementation references used by this unified server.',
      'inputSchema': _emptySchema,
    },
    {
      'name': 'flutter_design.doctor',
      'title': 'Report FlutterDesign MCP health',
      'description':
          'Reports Flutter SDK, upstream availability, executables, tool/resource counts, recent sanitized errors, and repair suggestions. It never repairs or installs anything.',
      'inputSchema': _emptySchema,
    },
  ];

  Future<List<Map<String, dynamic>>> _listTools() async {
    final tools = _ownedTools();

    toolRoutes.clear();
    await Future.wait(
      upstreams.values.map((upstream) async {
        final upstreamTools = await upstream.listTools();
        for (final tool in upstreamTools) {
          final originalName = tool['name']?.toString();
          if (originalName == null || originalName.isEmpty) continue;
          final publicName =
              'flutter_design.${upstream.spec.prefix}.$originalName';
          toolRoutes[publicName] = ToolRoute(upstream, originalName);
          tools.add({
            ...tool,
            'name': publicName,
            'title':
                '[${upstream.spec.displayName}] ${tool['title']?.toString() ?? originalName}',
            'description':
                ('[${upstream.spec.displayName}] ${tool['description']?.toString() ?? ''}')
                    .trim(),
          });
        }
      }),
    );

    tools.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    return tools;
  }

  Future<Map<String, dynamic>> _callTool(
    Object? id,
    Map<String, dynamic> params,
  ) async {
    final name = params['name']?.toString() ?? '';
    final arguments =
        (params['arguments'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};

    if (name == 'flutter_design.execute') {
      final result = await _runAutomation(arguments);
      return _toolResult(id, result, isError: result['ok'] != true);
    }
    if (name == 'flutter_design.capabilities') {
      final result = await _runAutomation({'action': 'Capabilities'});
      return _toolResult(id, result, isError: result['ok'] != true);
    }
    if (name == 'flutter_design.upstreams') {
      await _listTools();
      return _toolResult(id, _upstreamStatus());
    }
    if (name == 'flutter_design.refresh') {
      for (final upstream in upstreams.values) {
        await upstream.restart();
      }
      final tools = await _listTools();
      return _toolResult(id, {
        'ok': true,
        'toolCount': tools.length,
        'upstreams': _upstreamStatus()['upstreams'],
      });
    }
    if (name == 'flutter_design.sync_upstreams') {
      final target = arguments['target']?.toString() ?? 'All';
      final result = await _syncUpstreams(target);
      return _toolResult(id, result, isError: result['ok'] != true);
    }
    if (name == 'flutter_design.components') {
      try {
        return _toolResult(id, await _componentsPayload());
      } catch (error) {
        return _toolResult(id, {
          'ok': false,
          'error': _safeText(error.toString()),
        }, isError: true);
      }
    }
    if (name == 'flutter_design.reference_links') {
      return _toolResult(id, await _referenceLinksPayload());
    }
    if (name == 'flutter_design.doctor') {
      final result = await _doctorPayload();
      return _toolResult(id, result, isError: result['ok'] != true);
    }

    var route = toolRoutes[name];
    if (route == null) {
      await _listTools();
      route = toolRoutes[name];
    }
    if (route == null) return _error(id, -32602, "Unknown tool '$name'");

    try {
      final result = await route.upstream.callTool(
        route.originalName,
        arguments,
      );
      return {'jsonrpc': '2.0', 'id': id, 'result': result};
    } catch (error) {
      return _toolResult(id, {
        'ok': false,
        'upstream': route.upstream.spec.id,
        'tool': route.originalName,
        'error': _safeText(error.toString()),
      }, isError: true);
    }
  }

  Future<Map<String, dynamic>> _runAutomation(
    Map<String, dynamic> input,
  ) async {
    final action = input['action']?.toString() ?? '';
    final command = <String>[
      '-NoProfile',
      '-File',
      '$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}Invoke-FlutterClient.ps1',
      '-Action',
      action,
      '-Output',
      'Json',
    ];

    final arguments =
        (input['arguments'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    for (final item in (arguments['testPath'] as List<dynamic>? ?? const [])) {
      command.addAll(['-TestPath', item.toString()]);
    }
    final targetProjectRoot = arguments['targetProjectRoot']?.toString();
    if (targetProjectRoot != null && targetProjectRoot.isNotEmpty) {
      command.addAll(['-TargetProjectRoot', targetProjectRoot]);
    }
    final criticalAssets =
        (arguments['criticalAsset'] as List<dynamic>? ?? const []);
    if (criticalAssets.isNotEmpty) {
      command.addAll(['-CriticalAssetJson', jsonEncode(criticalAssets)]);
    }
    if (arguments['benchmark'] == true) command.add('-Benchmark');

    for (final field in ['requestId', 'model', 'reasoning', 'timeoutSeconds']) {
      final value = input[field];
      if (value != null) {
        final switchName = '-${field[0].toUpperCase()}${field.substring(1)}';
        command.addAll([switchName, value.toString()]);
      }
    }
    if (input['dryRun'] == true) command.add('-DryRun');

    final result = await Process.run(
      'pwsh',
      command,
      workingDirectory: projectRoot,
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    final stdoutText = result.stdout.toString().trim();
    if (stdoutText.isEmpty) {
      return {
        'ok': false,
        'category': 'internal',
        'error': {
          'code': 'empty_cli_result',
          'message': _safeText(result.stderr.toString()),
        },
      };
    }
    try {
      return jsonDecode(stdoutText) as Map<String, dynamic>;
    } catch (_) {
      return {
        'ok': false,
        'category': 'internal',
        'error': {
          'code': 'invalid_cli_result',
          'message': _safeText(stdoutText),
          'stderr': _safeText(result.stderr.toString()),
        },
      };
    }
  }

  Future<Map<String, dynamic>> _syncUpstreams(String target) async {
    const allowed = {'All', 'Toolkit', 'Devtools'};
    if (!allowed.contains(target)) {
      return {
        'ok': false,
        'error': {
          'code': 'invalid_target',
          'message': 'target must be All, Toolkit, or Devtools',
        },
      };
    }
    final script =
        '$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}Install-FlutterDesignMcpUpstreams.ps1';
    final result = await Process.run(
      'pwsh',
      ['-NoProfile', '-File', script, '-Target', target],
      workingDirectory: projectRoot,
      runInShell: true,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (result.exitCode != 0) {
      return {
        'ok': false,
        'exitCode': result.exitCode,
        'stdout': _safeText(result.stdout.toString()),
        'stderr': _safeText(result.stderr.toString()),
      };
    }
    for (final upstream in upstreams.values) {
      await upstream.restart();
    }
    final tools = await _listTools();
    return {
      'ok': true,
      'target': target,
      'toolCount': tools.length,
      'stdout': _safeText(result.stdout.toString()),
      'upstreams': _upstreamStatus()['upstreams'],
    };
  }

  Map<String, dynamic> _upstreamStatus() {
    return {
      'serverVersion': config['serverVersion'],
      'upstreams': upstreams.values.map((item) => item.status()).toList(),
      'implementationReferences':
          config['implementationReferences'] ?? const [],
    };
  }

  String get _skillRootPath =>
      '$projectRoot${Platform.pathSeparator}skill-package${Platform.pathSeparator}flutter-app-design';

  Map<String, dynamic> _textResource(
    String uri,
    String mimeType,
    String text,
  ) => {'uri': uri, 'mimeType': mimeType, 'text': text};

  List<Map<String, dynamic>> _localResources() => [
    {
      'uri': '$_localResourceScheme://components',
      'name': 'flutter-design-components',
      'title': 'FlutterDesign components',
      'description':
          'App-owned component catalog, selection policy, and replaced standard controls.',
      'mimeType': 'application/json',
    },
    {
      'uri': '$_localResourceScheme://selection-policy',
      'name': 'flutter-design-selection-policy',
      'title': 'FlutterDesign selection policy',
      'description':
          'Package-first policy for app-owned versus standard Material controls.',
      'mimeType': 'application/json',
    },
    {
      'uri': '$_localResourceScheme://reference-links',
      'name': 'flutter-design-reference-links',
      'title': 'FlutterDesign reference links',
      'description':
          'Upstream Flutter MCP repositories and implementation references.',
      'mimeType': 'application/json',
    },
    {
      'uri': '$_localResourceScheme://skill',
      'name': 'flutter-design-skill',
      'title': 'flutter-app-design skill root',
      'description': 'Canonical English flutter-app-design skill root.',
      'mimeType': 'text/markdown',
    },
    {
      'uri': '$_localResourceScheme://skill/controls-navigation',
      'name': 'flutter-design-skill-controls-navigation',
      'title': 'Skill partition: controls and navigation',
      'mimeType': 'text/markdown',
    },
    {
      'uri': '$_localResourceScheme://skill/pages-layout',
      'name': 'flutter-design-skill-pages-layout',
      'title': 'Skill partition: pages and layout',
      'mimeType': 'text/markdown',
    },
    {
      'uri': '$_localResourceScheme://skill/architecture-theme',
      'name': 'flutter-design-skill-architecture-theme',
      'title': 'Skill partition: architecture and theme',
      'mimeType': 'text/markdown',
    },
    {
      'uri': '$_localResourceScheme://mcp/upstreams',
      'name': 'flutter-design-mcp-upstreams',
      'title': 'FlutterDesign MCP upstream status',
      'description':
          'Availability, tool and resource counts, and recent errors of every configured upstream.',
      'mimeType': 'application/json',
    },
  ];

  Future<List<Map<String, dynamic>>> _listResources() async {
    final resources = <Map<String, dynamic>>[..._localResources()];
    final seen = resources.map((item) => item['uri'] as String).toSet();
    await Future.wait(
      upstreams.values.map((upstream) async {
        final upstreamResources = await upstream.listResources();
        for (final resource in upstreamResources) {
          final originalUri = resource['uri']?.toString();
          if (originalUri == null || originalUri.isEmpty) continue;
          final publicUri = _namespaceResourceUri(
            upstream.spec.prefix,
            originalUri,
          );
          if (!seen.add(publicUri)) continue;
          resources.add({
            ...resource,
            'uri': publicUri,
            'name':
                '${upstream.spec.prefix}:${resource['name']?.toString() ?? originalUri}',
            'title':
                '[${upstream.spec.displayName}] ${resource['title']?.toString() ?? resource['name']?.toString() ?? originalUri}',
            'description':
                ('[${upstream.spec.displayName}] ${resource['description']?.toString() ?? ''}')
                    .trim(),
          });
        }
      }),
    );
    return resources;
  }

  Future<List<Map<String, dynamic>>> _listResourceTemplates() async {
    final templates = <Map<String, dynamic>>[
      {
        'uriTemplate': '$_localResourceScheme://skill/{section}',
        'name': 'flutter-design-skill-section',
        'title': 'Skill section template',
        'description':
            'Direct link to any flutter-app-design skill section or reference partition.',
        'mimeType': 'text/markdown',
      },
    ];
    final seen = templates.map((item) => item['uriTemplate'] as String).toSet();
    await Future.wait(
      upstreams.values.map((upstream) async {
        final upstreamTemplates = await upstream.listResourceTemplates();
        for (final template in upstreamTemplates) {
          final originalTemplate = template['uriTemplate']?.toString();
          if (originalTemplate == null || originalTemplate.isEmpty) continue;
          final publicTemplate = _namespaceResourceUri(
            upstream.spec.prefix,
            originalTemplate,
          );
          if (!seen.add(publicTemplate)) continue;
          templates.add({
            ...template,
            'uriTemplate': publicTemplate,
            'name':
                '${upstream.spec.prefix}:${template['name']?.toString() ?? originalTemplate}',
            'title':
                '[${upstream.spec.displayName}] ${template['title']?.toString() ?? template['name']?.toString() ?? originalTemplate}',
            'description':
                ('[${upstream.spec.displayName}] ${template['description']?.toString() ?? ''}')
                    .trim(),
          });
        }
      }),
    );
    return templates;
  }

  // Publishing maps upstream resource URIs under flutter-design+<prefix>:// while
  // preserving RFC6570 template placeholders like {path} so clients can still
  // instantiate templates by substituting their variables.
  String _namespaceResourceUri(String prefix, String originalUri) {
    return '$_upstreamResourceSchemePrefix$prefix://${_encodePreservingTemplates(originalUri)}';
  }

  ({String prefix, String uri})? _denamespaceResourceUri(String uri) {
    if (!uri.startsWith(_upstreamResourceSchemePrefix)) return null;
    final prefixStart = _upstreamResourceSchemePrefix.length;
    final schemeEnd = uri.indexOf('://', prefixStart);
    if (schemeEnd < 0) return null;
    final prefixPart = uri.substring(prefixStart, schemeEnd);
    if (prefixPart.isEmpty) return null;
    final rest = uri.substring(schemeEnd + 3);

    // Format 1: flutter-design+<prefix>://<encoded-upstream-uri>
    if (!prefixPart.contains('+')) {
      final decoded = _decodePreservingTemplates(rest);
      if (decoded.isEmpty) return null;
      return (prefix: prefixPart, uri: decoded);
    }

    // Format 2: flutter-design+<prefix>+<upstreamScheme>://<rest>
    final parts = prefixPart.split('+');
    final prefix = parts[0];
    final scheme = parts.sublist(1).join('+');
    if (scheme == 'opaque') {
      final decoded = _decodePreservingTemplates(rest);
      if (decoded.isEmpty) return null;
      return (prefix: prefix, uri: decoded);
    }
    return (prefix: prefix, uri: '$scheme://$rest');
  }

  static String _encodePreservingTemplates(String uri) {
    final pattern = RegExp(r'\{[^{}]+\}');
    final buffer = StringBuffer();
    var last = 0;
    for (final match in pattern.allMatches(uri)) {
      if (match.start > last) {
        buffer.write(Uri.encodeComponent(uri.substring(last, match.start)));
      }
      buffer.write(match.group(0)!);
      last = match.end;
    }
    if (last < uri.length) {
      buffer.write(Uri.encodeComponent(uri.substring(last)));
    }
    return buffer.toString();
  }

  static String _decodePreservingTemplates(String text) {
    try {
      return Uri.decodeComponent(text);
    } catch (_) {
      return Uri.decodeFull(text);
    }
  }

  Future<Map<String, dynamic>> _readResource(Object? id, String? uri) async {
    if (uri == null || uri.isEmpty) {
      return _error(id, -32602, 'resources/read requires a uri');
    }
    final target = _denamespaceResourceUri(uri);
    if (target != null) {
      UpstreamServer? upstream;
      for (final item in upstreams.values) {
        if (item.spec.prefix == target.prefix) {
          upstream = item;
          break;
        }
      }
      if (upstream == null) {
        return _error(
          id,
          -32602,
          "Unknown upstream resource namespace '${target.prefix}'",
        );
      }
      try {
        final result = await upstream.readResource(target.uri);
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {
            ...result,
            'contents': [
              for (final item in result['contents'] as List)
                {
                  ...(item as Map).cast<String, dynamic>(),
                  'uri': _namespaceResourceUri(
                    target.prefix,
                    item['uri'] as String,
                  ),
                },
            ],
          },
        };
      } catch (error) {
        return _error(
          id,
          -32000,
          'Resource upstream ${upstream.spec.id}: ${_safeText(error.toString())}',
        );
      }
    }
    if (uri.startsWith('$_localResourceScheme://')) {
      final contents = await _localResourceContents(uri);
      if (contents == null) {
        return _error(id, -32602, "Unknown resource '$uri'");
      }
      return {
        'jsonrpc': '2.0',
        'id': id,
        'result': {
          'contents': [contents],
        },
      };
    }
    return _error(id, -32602, "Unknown resource '$uri'");
  }

  Future<Map<String, dynamic>?> _localResourceContents(String uri) async {
    switch (uri) {
      case '$_localResourceScheme://components':
        return _textResource(
          uri,
          'application/json',
          jsonEncode(await _componentsPayload()),
        );
      case '$_localResourceScheme://selection-policy':
        return _textResource(
          uri,
          'application/json',
          jsonEncode(await _selectionPolicyPayload()),
        );
      case '$_localResourceScheme://reference-links':
        return _textResource(
          uri,
          'application/json',
          jsonEncode(await _referenceLinksPayload()),
        );
      case '$_localResourceScheme://skill':
        return _fileResource(
          uri,
          '$_skillRootPath${Platform.pathSeparator}SKILL.md',
        );
      case '$_localResourceScheme://skill/controls-navigation':
        return _fileResource(
          uri,
          '$_skillRootPath${Platform.pathSeparator}references${Platform.pathSeparator}controls-navigation.md',
        );
      case '$_localResourceScheme://skill/pages-layout':
        return _fileResource(
          uri,
          '$_skillRootPath${Platform.pathSeparator}references${Platform.pathSeparator}pages-layout.md',
        );
      case '$_localResourceScheme://skill/architecture-theme':
        return _fileResource(
          uri,
          '$_skillRootPath${Platform.pathSeparator}references${Platform.pathSeparator}architecture-theme.md',
        );
      case '$_localResourceScheme://mcp/upstreams':
        return _textResource(
          uri,
          'application/json',
          jsonEncode(_upstreamStatus()),
        );
      default:
        if (uri.startsWith('$_localResourceScheme://skill/')) {
          final section = uri.substring(
            '$_localResourceScheme://skill/'.length,
          );
          final file = File(
            '$_skillRootPath${Platform.pathSeparator}references${Platform.pathSeparator}$section.md',
          );
          if (file.existsSync()) {
            return _fileResource(uri, file.path);
          }
        }
        return null;
    }
  }

  Future<Map<String, dynamic>?> _fileResource(String uri, String path) async {
    final file = File(path);
    if (!file.existsSync()) return null;
    return _textResource(uri, 'text/markdown', await file.readAsString());
  }

  Future<Map<String, dynamic>> _readJsonFile(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw FileSystemException('Required FlutterDesign file is missing', path);
    }
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _componentsPayload() async {
    final index = await _readJsonFile(
      '$_skillRootPath${Platform.pathSeparator}component_index.json',
    );
    final components =
        index['app_owned_components'] as List<dynamic>? ?? const [];
    final policy =
        index['selection_policy'] as Map<String, dynamic>? ??
        <String, dynamic>{};
    return {
      'version': index['version'],
      'componentCount': components.length,
      'selectionPolicy': policy,
      'replacedStandardControls':
          policy['hide_replaced_material_controls'] ?? const [],
      'allowStandardControls': policy['allow_material_controls'] ?? const [],
      'components': components
          .whereType<Map>()
          .map((item) => {'name': item['name'], 'category': item['category']})
          .toList(),
    };
  }

  Future<Map<String, dynamic>> _selectionPolicyPayload() async {
    final index = await _readJsonFile(
      '$_skillRootPath${Platform.pathSeparator}component_index.json',
    );
    return index['selection_policy'] as Map<String, dynamic>? ??
        <String, dynamic>{};
  }

  Future<Map<String, dynamic>> _referenceLinksPayload() async {
    final repositories = <String>[];
    for (final raw in (config['upstreams'] as List<dynamic>? ?? const [])) {
      final value = (raw as Map<String, dynamic>)['repository']?.toString();
      if (value != null && value.isNotEmpty && !repositories.contains(value)) {
        repositories.add(value);
      }
    }
    final implementations = <String>[];
    for (final raw
        in (config['implementationReferences'] as List<dynamic>? ?? const [])) {
      final value = raw.toString();
      if (value.isNotEmpty && !implementations.contains(value)) {
        implementations.add(value);
      }
    }
    return {
      'repositories': repositories,
      'implementationReferences': implementations,
      'links': [...repositories, ...implementations],
    };
  }

  Future<Map<String, dynamic>> _doctorPayload() async {
    await _listTools();
    await _listResources();
    final sdkRoot =
        (config['sdkRoot'] as String?) ??
        r'D:\vibecoding\sdk\flutterdesign-mcp';
    final upstreamReports = <Map<String, dynamic>>[];
    var availableUpstreams = 0;
    var upstreamToolCount = 0;
    var upstreamResourceCount = 0;
    for (final upstream in upstreams.values) {
      final command = upstream.spec.resolveCommand();
      final present = _commandExists(command);
      if (upstream.initialized) availableUpstreams++;
      upstreamToolCount += upstream.cachedTools.length;
      upstreamResourceCount += upstream.cachedResources.length;
      upstreamReports.add({
        'id': upstream.spec.id,
        'displayName': upstream.spec.displayName,
        'repository': upstream.spec.repository,
        'executable': command,
        'executablePresent': present,
        'available': upstream.initialized,
        'toolCount': upstream.cachedTools.length,
        'resourceCount': upstream.cachedResources.length,
        'lastError': upstream.lastError,
        'recentErrors': upstream.recentErrors,
        'repair': present
            ? (upstream.lastError == null
                  ? null
                  : 'Re-run flutter_design.refresh, or command/Install-FlutterDesignMcpUpstreams.ps1 to rebuild this upstream.')
            : 'Run command/Install-FlutterDesignMcpUpstreams.ps1 (local clone and build), or set '
                  'FLUTTER_DESIGN_MCP_${upstream.spec.id.toUpperCase()}_COMMAND to a locally built server.',
      });
    }
    return {
      'ok': true,
      'serverVersion': config['serverVersion'],
      'projectRoot': projectRoot,
      'flutterSdk': _resolveFlutterSdk(),
      'mcpInstallFolder': sdkRoot,
      'upstreams': upstreamReports,
      'counts': {
        'ownedTools': _ownedTools().length,
        'upstreamTools': upstreamToolCount,
        'upstreamResources': upstreamResourceCount,
        'upstreams': upstreams.length,
        'availableUpstreams': availableUpstreams,
      },
      'roots': {
        'consumerRootCount': consumerRoots.length,
        'source': consumerRoots.isEmpty
            ? 'client-not-provided'
            : 'client-roots/list',
        'roots': consumerRoots,
      },
      'notes': [
        'doctor only reports state and repair suggestions; it never installs, kills, or repairs anything automatically.',
      ],
    };
  }

  Map<String, dynamic> _resolveFlutterSdk() {
    final candidates = [
      Platform.environment['FLUTTER_ROOT'],
      Platform.environment['FLUTTER_HOME'],
      r'D:\vibecoding\sdk\flutter-3.47.5',
      r'D:\vibecoding\sdk\flutter',
    ].whereType<String>();

    String? sdkPath;
    for (final candidate in candidates) {
      if (candidate.isNotEmpty && Directory(candidate).existsSync()) {
        sdkPath = candidate;
        break;
      }
    }

    final flutterBat = sdkPath != null
        ? '$sdkPath${Platform.pathSeparator}bin${Platform.pathSeparator}flutter.bat'
        : 'flutter';
    final dartBat = sdkPath != null
        ? '$sdkPath${Platform.pathSeparator}bin${Platform.pathSeparator}cache${Platform.pathSeparator}dart-sdk${Platform.pathSeparator}bin${Platform.pathSeparator}dart.exe'
        : _dartExecutable();
    final dartFallback = sdkPath != null && !File(dartBat).existsSync()
        ? '$sdkPath${Platform.pathSeparator}bin${Platform.pathSeparator}dart.bat'
        : dartBat;
    final resolvedDart = File(dartFallback).existsSync()
        ? dartFallback
        : _dartExecutable();

    return {
      'flutterRoot': sdkPath ?? 'not-found',
      'flutterPresent': sdkPath != null && File(flutterBat).existsSync(),
      'flutterExecutable': flutterBat,
      'flutterVersion': '3.47.5',
      'dartExecutable': resolvedDart,
      'dartExecutablePresent': _commandExists(resolvedDart),
    };
  }

  String _dartExecutable() {
    final dartUpstream = upstreams['dart'];
    if (dartUpstream != null) return dartUpstream.spec.resolveCommand();
    return 'dart';
  }

  // Roots belong to the MCP client. The server asks the client for its consumer
  // roots after initialize and caches them; the library's own root is never
  // reported when the client provides nothing.
  Future<void> _syncRoots() async {
    if (clientCapabilities['roots'] == null) return;
    final requestId = 'srv-roots-${serverRequestSequence++}';
    final completer = Completer<Map<String, dynamic>>();
    serverRequests[requestId] = completer;
    _write({
      'jsonrpc': '2.0',
      'id': requestId,
      'method': 'roots/list',
      'params': <String, dynamic>{},
    });
    try {
      final result = await completer.future.timeout(const Duration(seconds: 3));
      consumerRoots
        ..clear()
        ..addAll(_normalizeRoots(result['roots']));
      for (final upstream in upstreams.values) {
        if (upstream.initialized) {
          upstream.notify(
            'notifications/roots/list_changed',
            <String, dynamic>{},
          );
        }
      }
    } catch (_) {
      // Roots are optional for a client: keep the previous value unchanged.
    } finally {
      serverRequests.remove(requestId);
    }
  }

  List<Map<String, dynamic>> _normalizeRoots(Object? raw) {
    final roots = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final item in (raw as List<dynamic>? ?? const [])) {
      if (item is! Map) continue;
      final value = item.cast<String, dynamic>();
      final uri = value['uri']?.toString();
      if (uri == null || uri.isEmpty) continue;
      final parsed = Uri.tryParse(uri);
      // Plain paths and non-file schemes are rejected; standard MCP roots must be file: URIs.
      if (parsed == null || !parsed.hasScheme || parsed.scheme != 'file') {
        continue;
      }
      if (!seen.add(uri)) continue;
      roots.add({'uri': uri, if (value['name'] != null) 'name': value['name']});
    }
    return roots;
  }

  void _handleResponse(Map<String, dynamic> message) {
    final rawId = message['id']?.toString();
    if (rawId == null) return;
    final completer = serverRequests.remove(rawId);
    if (completer == null || completer.isCompleted) return;
    if (message['error'] != null) {
      completer.completeError(StateError(jsonEncode(message['error'])));
      return;
    }
    completer.complete(
      (message['result'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
    );
  }

  Map<String, dynamic> _toolResult(
    Object? id,
    Object value, {
    bool isError = false,
  }) {
    final text = jsonEncode(value);
    return {
      'jsonrpc': '2.0',
      'id': id,
      'result': {
        'content': [
          {'type': 'text', 'text': text},
        ],
        'structuredContent': value,
        'isError': isError,
      },
    };
  }

  Map<String, dynamic> _error(Object? id, int code, String message) => {
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  };

  void _write(Map<String, dynamic> message) {
    stdout.writeln(jsonEncode(message));
  }
}

const _emptySchema = <String, dynamic>{
  'type': 'object',
  'properties': <String, dynamic>{},
  'additionalProperties': false,
};

class ToolRoute {
  ToolRoute(this.upstream, this.originalName);
  final UpstreamServer upstream;
  final String originalName;
}

class UpstreamSpec {
  UpstreamSpec({
    required this.id,
    required this.prefix,
    required this.displayName,
    required this.repository,
    required this.command,
    required this.arguments,
    required this.localCommand,
  });

  factory UpstreamSpec.fromJson(Map<String, dynamic> json, String sdkRoot) {
    final localRelative = json['localRelativeCommand']?.toString();
    final localCommand = localRelative == null
        ? null
        : sdkRoot +
              Platform.pathSeparator +
              localRelative.replaceAll('\\', Platform.pathSeparator);
    return UpstreamSpec(
      id: json['id'].toString(),
      prefix: json['prefix'].toString(),
      displayName: json['displayName'].toString(),
      repository: json['repository'].toString(),
      command: json['command'].toString(),
      arguments: (json['arguments'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      localCommand: localCommand,
    );
  }

  final String id;
  final String prefix;
  final String displayName;
  final String repository;
  final String command;
  final List<String> arguments;
  final String? localCommand;

  String resolveCommand() {
    final envKey = 'FLUTTER_DESIGN_MCP_${id.toUpperCase()}_COMMAND';
    final envCommand = Platform.environment[envKey];
    if (envCommand != null && envCommand.trim().isNotEmpty) {
      return envCommand.trim();
    }
    if (localCommand != null && File(localCommand!).existsSync()) {
      return localCommand!;
    }
    return command;
  }
}

class UpstreamServer {
  UpstreamServer(this.spec, {this.getRoots});

  final UpstreamSpec spec;
  final List<Map<String, dynamic>> Function()? getRoots;
  Process? process;
  Future<void>? starting;
  StreamSubscription<String>? stdoutSubscription;
  StreamSubscription<String>? stderrSubscription;
  final Map<Object, Completer<Map<String, dynamic>>> pending = {};
  final List<String> recentErrors = [];
  List<Map<String, dynamic>> cachedTools = [];
  List<Map<String, dynamic>> cachedResources = [];
  List<Map<String, dynamic>> cachedResourceTemplates = [];
  int sequence = 1;
  String? lastError;
  bool initialized = false;

  Future<List<Map<String, dynamic>>> listTools() async {
    try {
      await _ensureStarted();
      final result = await _request('tools/list', <String, dynamic>{});
      cachedTools = ((result['tools'] as List<dynamic>?) ?? const [])
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
      return cachedTools;
    } catch (error) {
      lastError ??= _safeText(error.toString());
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> listResources() async {
    try {
      await _ensureStarted();
      final result = await _request('resources/list', <String, dynamic>{});
      cachedResources = ((result['resources'] as List<dynamic>?) ?? const [])
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
      return cachedResources;
    } catch (error) {
      lastError ??= _safeText(error.toString());
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> listResourceTemplates() async {
    try {
      await _ensureStarted();
      final result = await _request(
        'resources/templates/list',
        <String, dynamic>{},
      );
      cachedResourceTemplates =
          ((result['resourceTemplates'] as List<dynamic>?) ?? const [])
              .whereType<Map>()
              .map((item) => item.cast<String, dynamic>())
              .toList();
      return cachedResourceTemplates;
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> readResource(String uri) async {
    await _ensureStarted();
    return _request('resources/read', {'uri': uri});
  }

  Future<Map<String, dynamic>> callTool(
    String name,
    Map<String, dynamic> arguments,
  ) async {
    await _ensureStarted();
    return _request('tools/call', {'name': name, 'arguments': arguments});
  }

  Future<void> restart() async {
    await stop();
    cachedTools = [];
    cachedResources = [];
    cachedResourceTemplates = [];
    lastError = null;
    initialized = false;
  }

  Future<void> stop() async {
    await stdoutSubscription?.cancel();
    await stderrSubscription?.cancel();
    stdoutSubscription = null;
    stderrSubscription = null;
    for (final completer in pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Upstream ${spec.id} stopped'));
      }
    }
    pending.clear();
    process?.kill();
    process = null;
    initialized = false;
  }

  Future<void> _ensureStarted() async {
    if (process != null && initialized) return;
    final currentStart = starting;
    if (currentStart != null) return currentStart;
    final nextStart = _start();
    starting = nextStart;
    try {
      await nextStart;
    } finally {
      starting = null;
    }
  }

  Future<void> _start() async {
    final command = spec.resolveCommand();
    if (!_commandExists(command)) {
      lastError =
          '${spec.displayName} unavailable: executable not found: $command';
      throw StateError(lastError!);
    }
    try {
      process = await Process.start(
        command,
        spec.arguments,
        runInShell:
            Platform.isWindows &&
            (command.toLowerCase().endsWith('.bat') ||
                command.toLowerCase().endsWith('.cmd')),
      );
    } catch (error) {
      lastError = '${spec.displayName} unavailable: $command: $error';
      throw StateError(lastError!);
    }

    stdoutSubscription = process!.stdout
        .transform(const Utf8Decoder())
        .transform(const LineSplitter())
        .listen(_handleLine, onError: _handleUpstreamEncodingError);
    stderrSubscription = process!.stderr
        .transform(const Utf8Decoder())
        .transform(const LineSplitter())
        .listen((line) {
          if (line.trim().isEmpty) return;
          recentErrors.add(_safeText(line));
          if (recentErrors.length > 8) recentErrors.removeAt(0);
        }, onError: _handleUpstreamEncodingError);

    final started = process!;
    unawaited(started.exitCode.then((code) => _handleExit(started, code)));

    try {
      await _request('initialize', {
        'protocolVersion': _protocolVersion,
        'capabilities': {
          'roots': {'listChanged': false},
        },
        'clientInfo': {'name': 'flutter-design', 'version': '2.1.0'},
      }, timeout: const Duration(seconds: 12));
      _notify('notifications/initialized', <String, dynamic>{});
      initialized = true;
    } catch (error) {
      // A failed handshake must not leave an orphan process behind.
      lastError ??= _safeText(error.toString());
      recentErrors.add(lastError!);
      if (recentErrors.length > 8) recentErrors.removeAt(0);
      await stop();
      rethrow;
    }
  }

  // An upstream that exits (or fails) settles every in-flight request with an
  // error, clears the pending map, drops the process, and keeps a sanitized
  // error so later calls fail fast instead of waiting for their timeout.
  void _handleExit(Process exited, int code) {
    if (!identical(process, exited)) return;
    lastError = '${spec.displayName} exited with code $code';
    recentErrors.add(lastError!);
    if (recentErrors.length > 8) recentErrors.removeAt(0);
    initialized = false;
    cachedTools = [];
    cachedResources = [];
    cachedResourceTemplates = [];
    for (final completer in pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError(lastError!));
      }
    }
    pending.clear();
    unawaited(stdoutSubscription?.cancel());
    unawaited(stderrSubscription?.cancel());
    stdoutSubscription = null;
    stderrSubscription = null;
    process = null;
  }

  void _handleLine(String line) {
    if (line.trim().isEmpty) return;
    Map<String, dynamic> message;
    try {
      message = jsonDecode(line) as Map<String, dynamic>;
    } catch (_) {
      recentErrors.add(_safeText(line));
      return;
    }

    // Upstream-initiated requests or notifications: method is present.
    // Upstream roots/list requests must NOT be misclassified as numeric responses.
    if (message['method'] != null) {
      final method = message['method']?.toString();
      final id = message['id'];
      if (method == 'roots/list') {
        if (id != null) {
          _sendResponse(id, {'roots': getRoots?.call() ?? const []});
        }
        return;
      }
      if (method == 'ping') {
        if (id != null) {
          _sendResponse(id, <String, dynamic>{});
        }
        return;
      }
      if (id != null) {
        _sendError(id, -32601, 'Method not found');
      }
      return;
    }

    final rawId = message['id'];
    if (rawId == null) return;
    final completer = pending.remove(rawId is num ? rawId.toInt() : rawId);
    if (completer == null || completer.isCompleted) return;
    if (message['error'] != null) {
      completer.completeError(StateError(jsonEncode(message['error'])));
      return;
    }
    completer.complete(
      (message['result'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{},
    );
  }

  void _sendResponse(Object id, Map<String, dynamic> result) {
    if (process == null) return;
    process!.stdin.writeln(
      jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result}),
    );
  }

  void _sendError(Object id, int code, String message) {
    if (process == null) return;
    process!.stdin.writeln(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'error': {'code': code, 'message': message},
      }),
    );
  }

  void notify(String method, Map<String, dynamic> params) =>
      _notify(method, params);

  // Upstream MCP servers must speak UTF-8 JSON-RPC. A malformed byte stream is
  // reported as this upstream's explicit boundary error and the upstream is
  // stopped, so the aggregator keeps serving its own tools without silently
  // reinterpreting another process's bytes.
  void _handleUpstreamEncodingError(Object error) {
    lastError =
        '${spec.displayName} output is not UTF-8: ${_safeText(error.toString())}';
    recentErrors.add(lastError!);
    if (recentErrors.length > 8) recentErrors.removeAt(0);
    initialized = false;
    unawaited(stop());
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Map<String, dynamic> params, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final id = sequence++;
    final completer = Completer<Map<String, dynamic>>();
    pending[id] = completer;
    process!.stdin.writeln(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    // IOSink queues each JSON line in order. An explicit flush binds the sink
    // while it drains, rejecting concurrent upstream roots/ping replies.
    try {
      return await completer.future.timeout(timeout);
    } finally {
      pending.remove(id);
    }
  }

  void _notify(String method, Map<String, dynamic> params) {
    process!.stdin.writeln(
      jsonEncode({'jsonrpc': '2.0', 'method': method, 'params': params}),
    );
  }

  Map<String, dynamic> status() {
    final command = spec.resolveCommand();
    return {
      'id': spec.id,
      'prefix': spec.prefix,
      'displayName': spec.displayName,
      'repository': spec.repository,
      'command': command,
      'executablePresent': _commandExists(command),
      'available': initialized,
      'toolCount': cachedTools.length,
      'resourceCount': cachedResources.length,
      'templateCount': cachedResourceTemplates.length,
      'lastError': lastError,
      'recentErrors': recentErrors,
    };
  }
}

bool _commandExists(String command) {
  if (command.contains(Platform.pathSeparator) ||
      command.contains('/') ||
      command.contains('\\\\')) {
    return File(command).existsSync();
  }
  final path = Platform.environment['PATH'];
  if (path == null || path.isEmpty) return false;
  final extensions = Platform.isWindows
      ? <String>['', '.exe', '.cmd', '.bat', '.com']
      : const <String>[''];
  for (final directory in path.split(Platform.isWindows ? ';' : ':')) {
    if (directory.trim().isEmpty) continue;
    for (final extension in extensions) {
      if (File(
        '$directory${Platform.pathSeparator}$command$extension',
      ).existsSync()) {
        return true;
      }
    }
  }
  return false;
}

String _safeText(String input) {
  var value = input;
  // URLs with credentials: scheme://user:pass@host
  value = value.replaceAllMapped(
    RegExp(r'([a-zA-Z][a-zA-Z0-9+.-]*://)([^:\s/@]+):([^@\s/]+)@'),
    (m) => '${m[1]}${m[2]}:[REDACTED]@',
  );
  // Authorization headers / fields (handles optional Bearer and optional quotes)
  value = value.replaceAllMapped(
    RegExp(
      r'(authorization\s*[:=]\s*"?)(bearer\s+)?([^"\s,;]+)("?)',
      caseSensitive: false,
    ),
    (m) => '${m[1]}${m[2] ?? ''}[REDACTED]${m[4]}',
  );
  // Quoted JSON credentials: "apiKey": "secret" or unquoted apiKey: secret
  value = value.replaceAllMapped(
    RegExp(
      r'("?(?:api[_-]?key|token|password|secret|access_token|refresh_token)"?\s*[:=]\s*"?)([^"\s,;]+)("?)',
      caseSensitive: false,
    ),
    (m) => '${m[1]}[REDACTED]${m[3]}',
  );
  // ws/http local auth tokens (e.g. Dart VM Service: ws://127.0.0.1:1234/<auth-code>/ws)
  value = value.replaceAllMapped(
    RegExp(
      r'((?:ws|http)://(?:127\.0\.0\.1|localhost|\[::1\]):\d+/)([^/\s]+)(/ws)?',
      caseSensitive: false,
    ),
    (m) => '${m[1]}[REDACTED]${m[3] ?? ''}',
  );
  if (value.length > 2000) value = value.substring(0, 2000);
  return value;
}
