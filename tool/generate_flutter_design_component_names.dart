import 'dart:convert';
import 'dart:io';

/// Run after editing component_index.json; runtime labels use its exact names.
void main() {
  final index =
      jsonDecode(
            File(
              'skill-package/flutter-app-design/component_index.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final records = [
    ...(index['app_owned_components'] as List),
    ...(index['standard_components'] as List),
  ];
  String literal(String value) =>
      "'${value.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";
  final output = StringBuffer(
    '// Generated from the FlutterDesign component query index.\n'
    'const flutterDesignChineseNames = <String, String>{\n',
  );
  for (final record in records.cast<Map>()) {
    output.writeln(
      '  ${literal(record['name'] as String)}: ${literal(record['chineseName'] as String)},',
    );
  }
  output.writeln('};');
  File(
    'lib/src/package/flutter_design_component_names.dart',
  ).writeAsStringSync(output.toString());
}
