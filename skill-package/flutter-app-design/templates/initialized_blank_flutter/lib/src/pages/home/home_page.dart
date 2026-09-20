import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    this.backdropRequested = false,
    this.backdropEffective = false,
    this.backdropSupported = false,
    this.backdropReason = 'disabled',
    this.onBackdropChanged,
  });

  final bool backdropRequested;
  final bool backdropEffective;
  final bool backdropSupported;
  final String backdropReason;
  final ValueChanged<bool>? onBackdropChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.apps_rounded,
                size: 40,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text('Ready', style: theme.textTheme.headlineSmall),
              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.windows) ...[
                const SizedBox(height: 24),
                SizedBox(
                  width: 360,
                  child: SwitchListTile(
                    key: const ValueKey('windows-acrylic-toggle'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    value: backdropRequested,
                    onChanged: (backdropSupported || backdropRequested)
                        ? onBackdropChanged
                        : null,
                    title: const Text('Acrylic 背景'),
                    subtitle: Text(
                      backdropEffective
                          ? '已启用系统 Acrylic'
                          : backdropRequested
                              ? '当前已回退为不透明背景：$backdropReason'
                              : backdropSupported
                                  ? '可用；启用后由 Windows 绘制系统背景'
                                  : '当前环境不可用：$backdropReason',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
