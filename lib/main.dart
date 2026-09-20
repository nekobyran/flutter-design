import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';

import 'src/app.dart';

void main() {
  final workspaceDesktop =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  if (workspaceDesktop) {
    runFdWorkspaceDesktopApp(
      home: (context, viewId) => LumaShowcaseApp(viewId: viewId),
    );
    return;
  }
  runApp(const LumaShowcaseApp());
}
