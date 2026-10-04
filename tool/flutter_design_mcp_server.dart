import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _protocolVersion = '2025-06-18';

void main(List<String> args) async {
  final projectRoot = _argValue(args, '--project-root') ?? Directory.current.path;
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
  late final Map<String, dynamic> config;
  late final Map<String, dynamic> executeSchema;

  Future<void> run() async {
    await _loadConfig();
    await for (final line in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.trim().isEmpty) continue;
      Map<String, dynamic> request;
      try {
        request = jsonDecode(line) as Map<String, dynamic>;
      } catch (_) {
        _write(_error(null, -32700, 'Parse error'));
        continue;
      }
      final response = await _handle(request);
      if (response != null) _write(response);
    }
    for (final upstream in upstreams.values) {
      await upstream.stop();
    }
  }

  Future<void> _loadConfig() async {
    final configFile = File('$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}flutter-design-mcp-upstreams.json');
    config = jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;

    final contractFile = File('$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}flutter-design-contract.json');
    final contract = jsonDecode(await contractFile.readAsString()) as Map<String, dynamic>;
    executeSchema = <String, dynamic>{
      'type': 'object',
      'required': ['action'],
      'properties': contract['properties'],
      'additionalProperties': false,
    };

    final sdkRoot = (config['sdkRoot'] as String?) ?? r'D:\vibecoding\sdk\flutterdesign-mcp';
    for (final raw in (config['upstreams'] as List<dynamic>? ?? const [])) {
      final item = raw as Map<String, dynamic>;
      if (item['enabled'] != true) continue;
      final spec = UpstreamSpec.fromJson(item, sdkRoot);
      upstreams[spec.id] = UpstreamServer(spec);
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
        return {
          'jsonrpc': '2.0',
          'id': id,
          'result': {
            'protocolVersion': _protocolVersion,
            'capabilities': {
              'tools': {'listChanged': true},
            },
            'serverInfo': {
              'name': 'flutter-design',
              'version': config['serverVersion'] ?? '2.0.0',
            },
            'instructions':
                'FlutterDesign unified MCP. Local automation tools are always available; official and third-party Flutter MCP tools are exposed under flutter_design.<prefix>.<tool> when their local upstream server is available.',
          },
        };
      case 'notifications/initialized':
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
        final params = (request['params'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
        return _callTool(id, params);
      default:
        return _error(id, -32601, 'Method not found');
    }
  }

  Future<List<Map<String, dynamic>>> _listTools() async {
    final tools = <Map<String, dynamic>>[
      {
        'name': 'flutter_design.execute',
        'title': 'Execute FlutterDesign action',
        'description': 'Runs the existing versioned FlutterDesign CLI/MCP automation contract.',
        'inputSchema': executeSchema,
      },
      {
        'name': 'flutter_design.capabilities',
        'title': 'Get FlutterDesign capabilities',
        'description': 'Returns the existing FlutterDesign automation capabilities.',
        'inputSchema': _emptySchema,
      },
      {
        'name': 'flutter_design.upstreams',
        'title': 'Inspect unified Flutter MCP upstreams',
        'description': 'Shows official and third-party Flutter MCP availability, tool counts, repositories, and local commands.',
        'inputSchema': _emptySchema,
      },
            {
        'name': 'flutter_design.refresh',
        'title': 'Refresh unified Flutter MCP upstreams',
        'description': 'Restarts upstream MCP processes and refreshes their tool catalogs.',
        'inputSchema': _emptySchema,
      },
      {
        'name': 'flutter_design.sync_upstreams',
        'title': 'Install or update Flutter MCP upstreams',
        'description': 'Clones or fast-forwards supported third-party Flutter MCP servers under D:\\vibecoding\\sdk and compiles their local executables.',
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
    ];

    toolRoutes.clear();
    await Future.wait(upstreams.values.map((upstream) async {
      final upstreamTools = await upstream.listTools();
      for (final tool in upstreamTools) {
        final originalName = tool['name']?.toString();
        if (originalName == null || originalName.isEmpty) continue;
        final publicName = 'flutter_design.${upstream.spec.prefix}.$originalName';
        toolRoutes[publicName] = ToolRoute(upstream, originalName);
        tools.add({
          ...tool,
          'name': publicName,
          'title': '[${upstream.spec.displayName}] ${tool['title']?.toString() ?? originalName}',
          'description': ('[${upstream.spec.displayName}] ${tool['description']?.toString() ?? ''}').trim(),
        });
      }
    }));

    tools.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
    return tools;
  }

  Future<Map<String, dynamic>> _callTool(Object? id, Map<String, dynamic> params) async {
    final name = params['name']?.toString() ?? '';
    final arguments = (params['arguments'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};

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

    var route = toolRoutes[name];
    if (route == null) {
      await _listTools();
      route = toolRoutes[name];
    }
    if (route == null) return _error(id, -32602, "Unknown tool '$name'");

    try {
      final result = await route.upstream.callTool(route.originalName, arguments);
      return {'jsonrpc': '2.0', 'id': id, 'result': result};
    } catch (error) {
      return _toolResult(
        id,
        {
          'ok': false,
          'upstream': route.upstream.spec.id,
          'tool': route.originalName,
          'error': _safeText(error.toString()),
        },
        isError: true,
      );
    }
  }

  Future<Map<String, dynamic>> _runAutomation(Map<String, dynamic> input) async {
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

    final arguments = (input['arguments'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    for (final item in (arguments['testPath'] as List<dynamic>? ?? const [])) {
      command.addAll(['-TestPath', item.toString()]);
    }
    final targetProjectRoot = arguments['targetProjectRoot']?.toString();
    if (targetProjectRoot != null && targetProjectRoot.isNotEmpty) {
      command.addAll(['-TargetProjectRoot', targetProjectRoot]);
    }
    final criticalAssets = (arguments['criticalAsset'] as List<dynamic>? ?? const []);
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
        'error': {'code': 'empty_cli_result', 'message': _safeText(result.stderr.toString())},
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
        'error': {'code': 'invalid_target', 'message': 'target must be All, Toolkit, or Devtools'},
      };
    }
    final script = '$projectRoot${Platform.pathSeparator}command${Platform.pathSeparator}Install-FlutterDesignMcpUpstreams.ps1';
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
      'implementationReferences': config['implementationReferences'] ?? const [],
    };
  }

  Map<String, dynamic> _toolResult(Object? id, Object value, {bool isError = false}) {
    final text = jsonEncode(value);
    return {
      'jsonrpc': '2.0',
      'id': id,
      'result': {
        'content': [
          {'type': 'text', 'text': text}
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
        : sdkRoot + Platform.pathSeparator + localRelative.replaceAll('\\', Platform.pathSeparator);
    return UpstreamSpec(
      id: json['id'].toString(),
      prefix: json['prefix'].toString(),
      displayName: json['displayName'].toString(),
      repository: json['repository'].toString(),
      command: json['command'].toString(),
      arguments: (json['arguments'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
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
    if (envCommand != null && envCommand.trim().isNotEmpty) return envCommand.trim();
    if (localCommand != null && File(localCommand!).existsSync()) return localCommand!;
    return command;
  }
}

class UpstreamServer {
  UpstreamServer(this.spec);

  final UpstreamSpec spec;
  Process? process;
  StreamSubscription<String>? stdoutSubscription;
  StreamSubscription<String>? stderrSubscription;
  final Map<int, Completer<Map<String, dynamic>>> pending = {};
  final List<String> recentErrors = [];
  List<Map<String, dynamic>> cachedTools = [];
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
      lastError = _safeText(error.toString());
      return const [];
    }
  }

  Future<Map<String, dynamic>> callTool(String name, Map<String, dynamic> arguments) async {
    await _ensureStarted();
    return _request('tools/call', {
      'name': name,
      'arguments': arguments,
    });
  }

  Future<void> restart() async {
    await stop();
    cachedTools = [];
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

        final command = spec.resolveCommand();
    if (!_commandExists(command)) {
      throw StateError('${spec.displayName} unavailable: executable not found: $command');
    }
    try {
      process = await Process.start(
        command,
        spec.arguments,
        runInShell: Platform.isWindows && (command.toLowerCase().endsWith('.bat') || command.toLowerCase().endsWith('.cmd')),
      );
    } catch (error) {
      throw StateError('${spec.displayName} unavailable: $command: $error');
    }

        stdoutSubscription = process!.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(_handleLine);
        stderrSubscription = process!.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((line) {
      if (line.trim().isEmpty) return;
      recentErrors.add(_safeText(line));
      if (recentErrors.length > 8) recentErrors.removeAt(0);
    });

    process!.exitCode.then((code) {
      if (process != null) {
        lastError = '${spec.displayName} exited with code $code';
        initialized = false;
      }
    });

    await _request('initialize', {
      'protocolVersion': _protocolVersion,
      'capabilities': {
        'roots': {'listChanged': false}
      },
      'clientInfo': {'name': 'flutter-design', 'version': '2.0.0'},
    }, timeout: const Duration(seconds: 12));
    _notify('notifications/initialized', <String, dynamic>{});
    initialized = true;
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
    final rawId = message['id'];
    if (rawId is! num) return;
    final completer = pending.remove(rawId.toInt());
    if (completer == null || completer.isCompleted) return;
    if (message['error'] != null) {
      completer.completeError(StateError(jsonEncode(message['error'])));
      return;
    }
    completer.complete((message['result'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{});
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Map<String, dynamic> params, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final id = sequence++;
    final completer = Completer<Map<String, dynamic>>();
    pending[id] = completer;
    process!.stdin.writeln(jsonEncode({
      'jsonrpc': '2.0',
      'id': id,
      'method': method,
      'params': params,
    }));
    await process!.stdin.flush();
    try {
      return await completer.future.timeout(timeout);
    } finally {
      pending.remove(id);
    }
  }

  void _notify(String method, Map<String, dynamic> params) {
    process!.stdin.writeln(jsonEncode({
      'jsonrpc': '2.0',
      'method': method,
      'params': params,
    }));
  }

  Map<String, dynamic> status() => {
        'id': spec.id,
        'prefix': spec.prefix,
        'displayName': spec.displayName,
        'repository': spec.repository,
        'command': spec.resolveCommand(),
        'available': initialized,
        'toolCount': cachedTools.length,
        'lastError': lastError,
        'recentErrors': recentErrors,
      };
}

bool _commandExists(String command) {
  if (command.contains(Platform.pathSeparator) || command.contains('/') || command.contains('\\\\')) {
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
      if (File('$directory${Platform.pathSeparator}$command$extension').existsSync()) return true;
    }
  }
  return false;
}

String _safeText(String input) {
  var value = input;
    value = value.replaceAll(RegExp(r'(authorization\s*[:=]\s*)(bearer\s+)?[^\s,;]+', caseSensitive: false), r'$1[REDACTED]');
    value = value.replaceAll(RegExp(r'((?:api[_-]?key|token|password|secret)\s*[:=]\s*)[^\s,;]+', caseSensitive: false), r'$1[REDACTED]');
  value = value.replaceAll(RegExp(r'(ws://(?:127\.0\.0\.1|localhost|\[::1\]):\d+/)[^/\s]+(/ws)?'), r'$1[REDACTED]$2');
  if (value.length > 2000) value = value.substring(0, 2000);
  return value;
}
