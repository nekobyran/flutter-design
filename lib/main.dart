import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';

import 'src/app.dart';

void main() {
  final desktop = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);
  if (desktop) {
    runFdWorkspaceDesktopApp(
      home: (context, viewId) => LumaShowcaseApp(viewId: viewId),
    );
    return;
  }
  runApp(const LumaShowcaseApp());
}
