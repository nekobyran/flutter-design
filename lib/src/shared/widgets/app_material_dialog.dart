import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

// Material Files 2026-08-06 (fc125003) builds dialogs with
// MaterialAlertDialogBuilder and Material Components 1.13.0. Its Material 3
// dialog theme resolves to m3_motion_fade_enter/exit. Keep these tokens in sync
// with those Android resources rather than approximating the motion by eye.
const appMaterialDialogEnterDuration = Duration(milliseconds: 400);
const appMaterialDialogExitDuration = Duration(milliseconds: 150);
const appMaterialDialogBeginScale = 0.80;
const appMaterialDialogEnterCurve = Cubic(0.1, 0.7, 0.1, 1);
const appMaterialDialogExitCurve = Cubic(0.3, 0, 0.8, 0.2);
const appMaterialDialogDesktopMaxBlurSigma = 18.0;
const appMaterialDialogDesktopMinWidth = 560.0;
const appMaterialDialogDesktopMaxWidth = 720.0;
const appMaterialDialogDesktopBottomRadius = 28.0;

bool _isAppMaterialDialogDesktop(TargetPlatform platform) {
  return platform == TargetPlatform.windows ||
      platform == TargetPlatform.macOS ||
      platform == TargetPlatform.linux;
}

bool appMaterialDialogUsesDesktopPresentation(BuildContext context) {
  return _isAppMaterialDialogDesktop(Theme.of(context).platform);
}

double _appMaterialDialogDesktopProgress(Animation<double> animation) {
  if (animation.status == AnimationStatus.reverse) {
    return 1 - appMaterialDialogExitCurve.transform(1 - animation.value);
  }
  return appMaterialDialogEnterCurve.transform(animation.value);
}

BoxConstraints _appMaterialDialogDesktopConstraints(
  BuildContext context, {
  double maxWidth = appMaterialDialogDesktopMaxWidth,
}) {
  final availableWidth = MediaQuery.sizeOf(context).width;
  final resolvedMaxWidth = math.min(maxWidth, availableWidth);
  final minWidth = math.min(appMaterialDialogDesktopMinWidth, resolvedMaxWidth);
  return BoxConstraints(minWidth: minWidth, maxWidth: resolvedMaxWidth);
}

/// Opens an official Material dialog with Material Files' Material 3 motion.
Future<T?> showAppMaterialDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  double desktopMaxWidth = appMaterialDialogDesktopMaxWidth,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final theme = Theme.of(context);
  final desktop = _isAppMaterialDialogDesktop(theme.platform);
  return navigator.push<T>(
    AppMaterialDialogRoute<T>(
      context: context,
      builder: builder,
      themes: themes,
      barrierDismissible: barrierDismissible,
      barrierColor: theme.dialogTheme.barrierColor ?? const Color(0x80000000),
      desktop: desktop,
      desktopMaxWidth: desktopMaxWidth,
      reduceMotion: MediaQuery.maybeOf(context)?.disableAnimations ?? false,
    ),
  );
}

class AppMaterialDialogRoute<T> extends DialogRoute<T> {
  AppMaterialDialogRoute({
    required super.context,
    required super.builder,
    required this.reduceMotion,
    super.themes,
    super.barrierDismissible = true,
    this.desktop = false,
    this.desktopMaxWidth = appMaterialDialogDesktopMaxWidth,
    Color? barrierColor,
  }) : super(
         barrierColor: desktop
             ? Colors.transparent
             : barrierColor ?? const Color(0x80000000),
         useSafeArea: !desktop,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
         animationStyle: const AnimationStyle(
           duration: appMaterialDialogEnterDuration,
           reverseDuration: appMaterialDialogExitDuration,
         ),
       );

  final bool reduceMotion;
  final bool desktop;
  final double desktopMaxWidth;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : appMaterialDialogEnterDuration;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : appMaterialDialogExitDuration;

  @override
  Widget buildModalBarrier() {
    if (!desktop) return super.buildModalBarrier();
    final blur = _AppMaterialDialogDesktopBlurAnimation(animation!);
    return AnimatedBuilder(
      animation: blur,
      builder: (context, child) {
        return BackdropFilter(
          key: const ValueKey('app-material-dialog-desktop-blur'),
          filter: ImageFilter.blur(sigmaX: blur.value, sigmaY: blur.value),
          child: ModalBarrier(
            dismissible: barrierDismissible,
            semanticsLabel: barrierLabel,
            barrierSemanticsDismissible: semanticsDismissible,
          ),
        );
      },
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion) return child;
    final opacity = _AppMaterialDialogOpacityAnimation(animation);
    if (desktop) {
      return FadeTransition(
        key: const ValueKey('app-material-dialog-fade'),
        opacity: opacity,
        child: SlideTransition(
          key: const ValueKey('app-material-dialog-desktop-slide'),
          position: animation.drive(
            Tween<Offset>(
              begin: const Offset(0, -1),
              end: Offset.zero,
            ).chain(CurveTween(curve: appMaterialDialogEnterCurve)),
          ),
          child: _AppMaterialDialogDesktopShell(
            desktop: true,
            maxWidth: desktopMaxWidth,
            child: child,
          ),
        ),
      );
    }
    final scale = _AppMaterialDialogScaleAnimation(animation);
    return FadeTransition(
      key: const ValueKey('app-material-dialog-fade'),
      opacity: opacity,
      child: ScaleTransition(
        key: const ValueKey('app-material-dialog-scale'),
        scale: scale,
        alignment: Alignment.center,
        child: _AppMaterialDialogDesktopShell(
          desktop: false,
          maxWidth: desktopMaxWidth,
          child: child,
        ),
      ),
    );
  }
}

class _AppMaterialDialogDesktopShell extends StatelessWidget {
  const _AppMaterialDialogDesktopShell({
    required this.desktop,
    required this.maxWidth,
    required this.child,
  });

  final bool desktop;
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!desktop) return child;
    final theme = Theme.of(context);
    final constraints = _appMaterialDialogDesktopConstraints(
      context,
      maxWidth: maxWidth,
    );
    final borderRadius = BorderRadius.vertical(
      bottom: Radius.circular(appMaterialDialogDesktopBottomRadius),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        key: const ValueKey('app-material-dialog-desktop-shell'),
        constraints: constraints,
        child: ClipRRect(
          key: const ValueKey('app-material-dialog-desktop-clip'),
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(
              dialogTheme: theme.dialogTheme.copyWith(
                alignment: Alignment.topCenter,
                insetPadding: EdgeInsets.zero,
                constraints: constraints,
                elevation: 0,
                shadowColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: borderRadius),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _AppMaterialDialogDesktopBlurAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _AppMaterialDialogDesktopBlurAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value =>
      appMaterialDialogDesktopMaxBlurSigma *
      _appMaterialDialogDesktopProgress(parent);
}

class _AppMaterialDialogScaleAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _AppMaterialDialogScaleAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value {
    // m3_motion_fade_exit.xml only fades; it does not shrink the dialog.
    if (parent.status == AnimationStatus.reverse) return 1;
    final progress = appMaterialDialogEnterCurve.transform(parent.value);
    return appMaterialDialogBeginScale +
        (1 - appMaterialDialogBeginScale) * progress;
  }
}

class _AppMaterialDialogOpacityAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _AppMaterialDialogOpacityAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value {
    if (parent.status == AnimationStatus.reverse) {
      final exitProgress = 1 - parent.value;
      return 1 - appMaterialDialogExitCurve.transform(exitProgress);
    }
    return appMaterialDialogEnterCurve.transform(parent.value);
  }
}

/// Content shell for [showAppMaterialDialog].
///
/// The package owns dialog scrolling and presentation; callers provide only
/// the title, content and actions for their modal workflow.
class AppMaterialDialog extends StatelessWidget {
  const AppMaterialDialog({
    super.key,
    this.icon,
    required this.title,
    required this.content,
    required this.actions,
  });

  final Widget? icon;
  final Widget title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: icon,
    title: title,
    content: content,
    actions: actions,
    scrollable: true,
  );
}

/// Text composer whose controller and focus live until the route is removed.
class AppMaterialTextInputDialog extends StatefulWidget {
  const AppMaterialTextInputDialog({
    super.key,
    required this.title,
    required this.label,
    this.confirmLabel = '确认',
    this.cancelLabel = '取消',
    this.multiline = false,
    this.maxLength,
    this.obscureText = false,
    this.trimValue = true,
  });

  final String title;
  final String label;
  final String confirmLabel;
  final String cancelLabel;
  final bool multiline;
  final int? maxLength;
  final bool obscureText;
  final bool trimValue;

  @override
  State<AppMaterialTextInputDialog> createState() =>
      _AppMaterialTextInputDialogState();
}

class _AppMaterialTextInputDialogState
    extends State<AppMaterialTextInputDialog> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final text = widget.trimValue ? _controller.text.trim() : _controller.text;
    if (text.isEmpty) {
      setState(() => _error = '请填写${widget.label}');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => AppMaterialDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      focusNode: _focusNode,
      obscureText: widget.obscureText,
      enableSuggestions: !widget.obscureText,
      autocorrect: !widget.obscureText,
      minLines: widget.multiline ? 2 : 1,
      maxLines: widget.multiline ? 4 : 1,
      maxLength: widget.maxLength,
      textInputAction: widget.multiline
          ? TextInputAction.newline
          : TextInputAction.done,
      onSubmitted: widget.multiline ? null : (_) => _submit(),
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: InputDecoration(labelText: widget.label, errorText: _error),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.cancelLabel),
      ),
      FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
    ],
  );
}

/// Opens an official Material [AlertDialog] with persistent inline validation.
///
/// The dialog follows the interaction pattern used by MaterialFiles: validation
/// owns dismissal, the IME confirm action submits, and invalid input keeps the
/// dialog open instead of relying on the default positive-button auto-dismiss.
Future<String?> showAppMaterialNameDialog(
  BuildContext context, {
  String title = '新建项目',
  String label = '项目名称',
  String cancelLabel = '取消',
  String confirmLabel = '创建',
}) {
  return showAppMaterialDialog<String>(
    context,
    builder: (context) => AppMaterialNameDialog(
      title: title,
      label: label,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
    ),
  );
}

class AppMaterialNameDialog extends StatefulWidget {
  const AppMaterialNameDialog({
    super.key,
    required this.title,
    required this.label,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  final String title;
  final String label;
  final String cancelLabel;
  final String confirmLabel;

  @override
  State<AppMaterialNameDialog> createState() => _AppMaterialNameDialogState();
}

class _AppMaterialNameDialogState extends State<AppMaterialNameDialog> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _errorText = '名称不能为空');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final desktop = _isAppMaterialDialogDesktop(Theme.of(context).platform);
    final title = desktop
        ? Row(
            key: const ValueKey('app-material-dialog-title-row'),
            children: [
              const Icon(Icons.create_new_folder_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.title,
                  key: const ValueKey('app-material-dialog-title'),
                ),
              ),
            ],
          )
        : Text(widget.title, key: const ValueKey('app-material-dialog-title'));
    return AppMaterialDialog(
      key: const ValueKey('official-material-dialog'),
      icon: desktop ? null : const Icon(Icons.create_new_folder_outlined),
      title: title,
      content: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: desktop ? 0 : 280,
          maxWidth: desktop ? appMaterialDialogDesktopMaxWidth - 48 : 420,
        ),
        child: TextField(
          key: const ValueKey('material-dialog-name-field'),
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
          decoration: InputDecoration(
            labelText: widget.label,
            errorText: _errorText,
            helperText: '确认前在弹窗内完成校验，错误时保持打开。',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
