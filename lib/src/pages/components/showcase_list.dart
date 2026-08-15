import 'package:flutter/material.dart';

class ShowcaseScrollScope extends InheritedWidget {
  const ShowcaseScrollScope({
    super.key,
    required this.embedded,
    required super.child,
  });

  final bool embedded;

  static bool isEmbedded(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<ShowcaseScrollScope>()
            ?.embedded ??
        false;
  }

  @override
  bool updateShouldNotify(ShowcaseScrollScope oldWidget) {
    return embedded != oldWidget.embedded;
  }
}

class ShowcaseList extends StatelessWidget {
  const ShowcaseList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (ShowcaseScrollScope.isEmbedded(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return Material(
      color: Colors.transparent,
      child: ListView(
        key: const PageStorageKey('component-showcase-list'),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        children: children,
      ),
    );
  }
}

class DemoSurface extends StatelessWidget {
  const DemoSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}
