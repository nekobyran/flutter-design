import 'package:flutter/material.dart';

import '../../shared/rules/app_rules_controller.dart';
import '../../shared/widgets/app_rules_editor.dart';

/// Showcase route that consumes the public rules editor capability.
class RulesPage extends StatelessWidget {
  const RulesPage({super.key, this.controller});

  final AppRulesController? controller;

  @override
  Widget build(BuildContext context) {
    return AppRulesEditor(controller: controller);
  }
}
