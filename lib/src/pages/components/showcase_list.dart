import 'package:flutter/material.dart';

class ShowcaseList extends StatelessWidget {
  const ShowcaseList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
