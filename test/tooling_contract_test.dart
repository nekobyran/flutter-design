import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/flutter_design_domain.dart';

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
      'resolveConsumerSmoke',
      'analyzeConsumerSmoke',
      'testConsumerSmoke',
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
    expect(domain, contains("'artifacts': artifacts"));\n    expect(domain, contains('Aggregate Flutter test host failed; retrying'));\n    expect(domain, contains('Connection closed before test suite loaded'));
    expect(workflow, contains('tool/flutter_design_action.dart'));
    expect(workflow, contains('verifyTemplateArchive'));
    expect(workflow, contains('android-release'));
    expect(workflow, contains('buildAndroidReleaseSlim'));\n    expect(workflow, contains('Upload blank template archive'));\n    expect(workflow, contains('Upload Android release artifacts'));\n    expect(workflow, contains('Upload Windows release artifacts'));\n    expect(workflow, contains('actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02'));
  });

  test('domain action result exposes stable machine-readable metadata', () {
    expect(
      parseFlutterDesignAction('buildAndroidRelease'),
      FlutterDesignAction.buildAndroidRelease,
    );
    expect(
      parseFlutterDesignAction('testConsumerSmoke'),
      FlutterDesignAction.testConsumerSmoke,
    );
    expect(
      parseFlutterDesignAction('verifyTemplateArchive'),
      FlutterDesignAction.verifyTemplateArchive,
    );

    const result = FlutterDesignActionResult(
      action: FlutterDesignAction.buildWindowsRelease,
      command: <String>['flutter', 'build', 'windows', '--release'],
      workingDirectory: 'project',
      exitCode: 0,
      stdout: 'ok',
      stderr: '',
      artifacts: <String>['build/windows/x64/runner/Release'],
    );
    final json = result.toJson();
    expect(json['status'], 'PASS');
    expect(json['exitCode'], 0);
    expect(
      json['artifacts'],
      <String>['build/windows/x64/runner/Release'],
    );
  });

}
