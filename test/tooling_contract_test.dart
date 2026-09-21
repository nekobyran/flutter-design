import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CLI MCP and CI share the FlutterDesign domain runner', () {
    final domain = File('tool/flutter_design_domain.dart').readAsStringSync();
    final cli = File('command/Invoke-FlutterClient.ps1').readAsStringSync();
    final mcp = File('tool/flutter_design_mcp.dart').readAsStringSync();
    final workflow = File(
      '.github/workflows/vnext-runtime-foundation.yml',
    ).readAsStringSync();

    for (final action in <String>[
      'resolveWorkspace',
      'formatCheck',
      'analyzeUi',
      'testUi',
      'analyzeWorkspace',
      'testWorkspace',
      'analyzeRoot',
      'testRoot',
      'resolveTemplate',
      'analyzeTemplate',
      'testTemplate',
      'syncTemplateArchive',
      'verifyTemplateArchive',
      'verifyKotlinSkill',
      'buildAndroidRelease',
      'buildAndroidReleaseSlim',
      'buildWindowsRelease',
      'buildBlankWindowsRelease',
    ]) {
      expect(domain, contains(action));
    }

    expect(cli, contains('tool/flutter_design_action.dart'));
    expect(cli, contains('BuildBlankWindowsRelease'));
    expect(mcp, contains('run_flutter_design_action'));
    expect(domain, contains("'artifacts': artifacts"));
    expect(workflow, contains('tool/flutter_design_action.dart'));
    expect(workflow, contains('verifyTemplateArchive'));
  });
}
