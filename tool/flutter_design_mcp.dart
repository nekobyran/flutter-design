import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'flutter_design_domain.dart';

Future<void> main() async {
  final domain = FlutterDesignDomain();
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    Object? id;
    try {
      final request = jsonDecode(line) as Map<String, Object?>;
      id = request['id'];
      final method = request['method'] as String?;
      switch (method) {
        case 'initialize':
          _respond(id, <String, Object?>{
            'protocolVersion': '2025-06-18',
            'capabilities': <String, Object?>{
              'tools': <String, Object?>{},
            },
            'serverInfo': <String, Object?>{
              'name': 'flutter-design',
              'version': '0.1.0',
            },
          });
        case 'notifications/initialized':
          break;
        case 'tools/list':
          _respond(id, <String, Object?>{
            'tools': <Object?>[
              <String, Object?>{
                'name': 'run_flutter_design_action',
                'description':
                    'Run one canonical FlutterDesign quality/build action and return its exact command, exit code, stdout and stderr.',
                'inputSchema': <String, Object?>{
                  'type': 'object',
                  'properties': <String, Object?>{
                    'action': <String, Object?>{
                      'type': 'string',
                      'enum': FlutterDesignAction.values
                          .map((action) => action.name)
                          .toList(growable: false),
                    },
                  },
                  'required': <String>['action'],
                  'additionalProperties': false,
                },
              },
            ],
          });
        case 'tools/call':
          final params =
              (request['params'] as Map<String, Object?>?) ??
                  const <String, Object?>{};
          if (params['name'] != 'run_flutter_design_action') {
            throw ArgumentError('Unknown tool: ${params['name']}');
          }
          final arguments =
              (params['arguments'] as Map<String, Object?>?) ??
                  const <String, Object?>{};
          final action = parseFlutterDesignAction(
            arguments['action'] as String? ?? '',
          );
          final result = await domain.run(action);
          _respond(id, <String, Object?>{
            'content': <Object?>[
              <String, Object?>{
                'type': 'text',
                'text': jsonEncode(result.toJson()),
              },
            ],
            'isError': !result.passed,
          });
        default:
          _error(id, -32601, 'Method not found: $method');
      }
    } on Object catch (error) {
      _error(id, -32603, error.toString());
    }
  }
}

void _respond(Object? id, Object? result) {
  stdout.writeln(jsonEncode(<String, Object?>{
    'jsonrpc': '2.0',
    'id': id,
    'result': result,
  }));
}

void _error(Object? id, int code, String message) {
  stdout.writeln(jsonEncode(<String, Object?>{
    'jsonrpc': '2.0',
    'id': id,
    'error': <String, Object?>{
      'code': code,
      'message': message,
    },
  }));
}
