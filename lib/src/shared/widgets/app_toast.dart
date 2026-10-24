import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_seamless_card.dart';

enum AppToastPlacement { bottom, topRight, top }

@immutable
class AppToastData {
  const AppToastData({
    required this.id,
    required this.message,
    required this.placement,
    required this.duration,
    this.title = '通知',
    this.onTap,
  });

  final int id;
  final String title;
  final String message;
  final AppToastPlacement placement;
  final Duration duration;
  final FutureOr<void> Function(BuildContext context)? onTap;
}

class AppToastController extends ChangeNotifier {
  final List<AppToastData> _items = <AppToastData>[];
  int _nextId = 1;

  List<AppToastData> get items => List.unmodifiable(_items);

  int show({
    required String message,
    AppToastPlacement placement = AppToastPlacement.bottom,
    Duration duration = const Duration(seconds: 5),
    String title = '通知',
    FutureOr<void> Function(BuildContext context)? onTap,
  }) {
    final id = _nextId++;
    _items.add(
      AppToastData(
        id: id,
        message: message,
        placement: placement,
        duration: duration,
        title: title,
        onTap: onTap,
      ),
    );
    notifyListeners();
    return id;
  }

  void dismiss(int id) {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    if (before != _items.length) notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}

class AppToastScope extends InheritedWidget {
  const AppToastScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AppToastController controller;

  static AppToastController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppToastScope>();
    assert(scope != null, 'AppToastScope is missing above this context.');
    return scope!.controller;
  }

  static AppToastController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppToastScope>()?.controller;

  @override
  bool updateShouldNotify(AppToastScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Overlay host for the three FlutterDesign toast families.
class AppToastHost extends StatefulWidget {
  const AppToastHost({
    super.key,
    required this.controller,
    required this.child,
  });

  final AppToastController controller;
  final Widget child;

  @override
  State<AppToastHost> createState() => _AppToastHostState();
}

class _AppToastHostState extends State<AppToastHost> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant AppToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final groups = <AppToastPlacement, List<AppToastData>>{
      for (final placement in AppToastPlacement.values) placement: [],
    };
    for (final item in widget.controller.items) {
      groups[item.placement]!.add(item);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        _BottomToastStack(
          items: groups[AppToastPlacement.bottom]!,
          onRemove: widget.controller.dismiss,
        ),
        _TopRightToastStack(
          items: groups[AppToastPlacement.topRight]!,
          onRemove: widget.controller.dismiss,
        ),
        _TopToastStack(
          items: groups[AppToastPlacement.top]!,
          onRemove: widget.controller.dismiss,
        ),
      ],
    );
  }
}

class _BottomToastStack extends StatelessWidget {
  const _BottomToastStack({required this.items, required this.onRemove});

  final List<AppToastData> items;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final bottomInset = MediaQuery.paddingOf(context).bottom + 20;
    final reverseIndexById = <int, int>{
      for (var index = 0; index < items.length; index++)
        items[items.length - index - 1].id: index,
    };
    return Positioned(
      left: 12,
      right: 12,
      bottom: bottomInset,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 246),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: ListView.separated(
              key: const ValueKey('app-bottom-toast-list'),
              reverse: true,
              shrinkWrap: true,
              primary: false,
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              findItemIndexCallback: (key) {
                if (key is! ValueKey<int>) return null;
                return reverseIndexById[key.value];
              },
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, reverseIndex) {
                final item = items[items.length - reverseIndex - 1];
                return _ToastTile(
                  key: ValueKey<int>(item.id),
                  data: item,
                  slot: reverseIndex,
                  onRemove: onRemove,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TopRightToastStack extends StatelessWidget {
  const _TopRightToastStack({required this.items, required this.onRemove});

  final List<AppToastData> items;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final available = MediaQuery.sizeOf(context).width - 32;
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 16,
      right: 16,
      width: math.min(360.0, available).clamp(0.0, 360.0).toDouble(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in items.reversed.take(3)) ...[
            _ToastTile(
              key: ValueKey<int>(item.id),
              data: item,
              slot: 0,
              onRemove: onRemove,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _TopToastStack extends StatelessWidget {
  const _TopToastStack({required this.items, required this.onRemove});

  final List<AppToastData> items;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 16,
      left: 16,
      right: 16,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            children: [
              for (final item in items.reversed.take(3)) ...[
                _ToastTile(
                  key: ValueKey<int>(item.id),
                  data: item,
                  slot: 0,
                  onRemove: onRemove,
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToastTile extends StatefulWidget {
  const _ToastTile({
    super.key,
    required this.data,
    required this.slot,
    required this.onRemove,
  });

  final AppToastData data;
  final int slot;
  final ValueChanged<int> onRemove;

  @override
  State<_ToastTile> createState() => _ToastTileState();
}

class _ToastTileState extends State<_ToastTile> with TickerProviderStateMixin {
  final GlobalKey _surfaceKey = GlobalKey();
  late final AnimationController _entry;
  late final AnimationController _lifetime;
  late final AnimationController _fadeExit;
  late final AnimationController _reflow;
  double _tileExtent = 0;
  double _reflowFrom = 0;
  bool _removing = false;
  bool _detailOpen = false;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _lifetime = AnimationController(vsync: this, duration: widget.data.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _beginExit();
      })
      ..forward();

    _reflow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
    _fadeExit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tileExtent = context.size?.height ?? _tileExtent;
      if (_reduceMotion) {
        _entry.value = 1;
      } else {
        _entry.forward();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _ToastTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.duration != widget.data.duration) {
      final progress = _lifetime.value;
      _lifetime.duration = widget.data.duration;
      _lifetime.value = progress;
    }
    if (widget.data.placement == AppToastPlacement.bottom &&
        oldWidget.slot != widget.slot) {
      _animateReflow(oldWidget.slot);
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    _lifetime.dispose();
    _fadeExit.dispose();
    _reflow.dispose();
    super.dispose();
  }

  void _animateReflow(int oldSlot) {
    final extent = (_tileExtent > 0 ? _tileExtent : 68) + 8;
    final slotDelta = (widget.slot - oldSlot) * extent;
    final compensation = slotDelta;
    if (_reduceMotion) {
      _reflow.stop();
      _reflowFrom = 0;
      _reflow.value = 1;
      return;
    }
    _reflowFrom = _reflowOffset + compensation;
    _reflow.forward(from: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tileExtent = context.size?.height ?? _tileExtent;
    });
  }

  double get _reflowOffset =>
      _reflowFrom * (1 - Curves.easeOutCubic.transform(_reflow.value));

  Future<void> _beginExit() async {
    if (_removing || !mounted) return;
    _removing = true;
    if (!_reduceMotion) {
      if (widget.data.placement == AppToastPlacement.topRight) {
        await _fadeExit.reverse();
      } else {
        await _entry.reverse();
      }
    }
    if (mounted) widget.onRemove(widget.data.id);
  }

  Future<void> _activate() async {
    if (_removing || _detailOpen) return;
    _lifetime.stop(canceled: false);
    final custom = widget.data.onTap;
    if (custom != null) {
      await custom(context);
    } else {
      setState(() => _detailOpen = true);
      try {
        await showAppSeamlessCard<void>(
          context,
          anchorKey: _surfaceKey,
          source: _visualSurface(interactive: false),
          expandedBuilder: (context, dismiss) =>
              _ToastDetail(data: widget.data, onClose: dismiss),
          sourceBorderRadius: BorderRadius.circular(24),
          targetBorderRadius: BorderRadius.circular(30),
          maxWidth: 620,
          maxHeight: 520,
        );
      } finally {
        if (mounted) setState(() => _detailOpen = false);
      }
    }
    if (mounted && !_removing && _lifetime.value < 1) {
      _lifetime.forward();
    }
  }

  Widget _visualSurface({required bool interactive}) {
    final scheme = Theme.of(context).colorScheme;
    final content = AnimatedBuilder(
      animation: Listenable.merge([_entry, _lifetime, _fadeExit, _reflow]),
      builder: (context, _) {
        final entry = Curves.easeOutCubic.transform(_entry.value);
        final progress = 1 - _lifetime.value;
        final textEntry = Curves.easeOutCubic.transform(
          ((_entry.value - .12) / .88).clamp(0.0, 1.0),
        );
        Widget body = Container(
          key: interactive ? _surfaceKey : null,

          constraints: const BoxConstraints(minHeight: 68),
          decoration: BoxDecoration(
            color: scheme.inverseSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: scheme.onInverseSurface.withValues(alpha: .10),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, 6),
                color: scheme.shadow.withValues(alpha: .14),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _iconForPlacement(widget.data.placement),
                      size: 22,
                      color: scheme.inversePrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Transform.rotate(
                        angle:
                            widget.data.placement == AppToastPlacement.topRight
                            ? (10 * math.pi / 180) * (1 - textEntry)
                            : 0,
                        alignment: Alignment.centerLeft,
                        child: Opacity(
                          opacity:
                              widget.data.placement ==
                                  AppToastPlacement.topRight
                              ? textEntry
                              : 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.data.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onInverseSurface,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.data.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: scheme.onInverseSurface.withValues(
                                        alpha: .92,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(
                  key: interactive
                      ? ValueKey('app-toast-progress-${widget.data.id}')
                      : null,
                  minHeight: 2,
                  value: progress,
                  color: scheme.inversePrimary,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ],
          ),
        );

        switch (widget.data.placement) {
          case AppToastPlacement.bottom:
            body = Transform.scale(
              key: interactive
                  ? ValueKey('app-toast-entry-scale-${widget.data.id}')
                  : null,
              scale: _bottomScale(_entry.value),
              alignment: Alignment.bottomCenter,
              child: body,
            );
          case AppToastPlacement.topRight:
            body = Transform.scale(
              scale: 1 + .12 * (1 - entry),
              alignment: Alignment.topRight,
              child: body,
            );
          case AppToastPlacement.top:
            body = ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                widthFactor: entry.clamp(.001, 1.0).toDouble(),
                child: body,
              ),
            );
        }
        return Opacity(
          opacity: _fadeExit.value * entry,
          child: Transform.translate(
            offset: Offset(
              0,
              widget.data.placement == AppToastPlacement.bottom
                  ? _reflowOffset
                  : 0,
            ),
            child: body,
          ),
        );
      },
    );

    if (!interactive) return content;
    final tappable = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: _activate,
        child: content,
      ),
    );
    final dismissKey = switch (widget.data.placement) {
      AppToastPlacement.bottom => 'app-bottom-toast-dismiss-${widget.data.id}',
      AppToastPlacement.topRight =>
        'app-top-right-toast-dismiss-${widget.data.id}',
      AppToastPlacement.top => 'app-top-toast-dismiss-${widget.data.id}',
    };
    return Dismissible(
      key: ValueKey(dismissKey),
      direction: DismissDirection.startToEnd,
      movementDuration: const Duration(milliseconds: 180),
      resizeDuration: Duration.zero,
      confirmDismiss: (_) async {
        _removing = true;
        _lifetime.stop(canceled: false);
        widget.onRemove(widget.data.id);
        return false;
      },
      child: tappable,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      excluding: _detailOpen,
      child: IgnorePointer(
        ignoring: _detailOpen,
        child: Opacity(
          key: ValueKey('app-toast-source-${widget.data.id}'),
          opacity: _detailOpen ? 0 : 1,
          child: _visualSurface(interactive: true),
        ),
      ),
    );
  }
}

double _bottomScale(double value) =>
    .70 + .30 * Curves.easeOutCubic.transform(value.clamp(0.0, 1.0));

IconData _iconForPlacement(AppToastPlacement placement) => switch (placement) {
  AppToastPlacement.bottom => Icons.notifications_active_outlined,
  AppToastPlacement.topRight => Icons.north_east_rounded,
  AppToastPlacement.top => Icons.vertical_align_top_rounded,
};

class _ToastDetail extends StatelessWidget {
  const _ToastDetail({required this.data, required this.onClose});

  final AppToastData data;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _iconForPlacement(data.placement),
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('app-toast-detail-close'),
                  onPressed: onClose,
                  tooltip: '关闭',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SelectionArea(
                child: SingleChildScrollView(
                  child: Text(
                    data.message,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const ValueKey('app-toast-copy-all'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: data.message));
                  if (!context.mounted) return;
                  AppToastScope.of(context).show(message: '已复制通知文本');
                },
                icon: const Icon(Icons.copy_all_rounded),
                label: const Text('一键复制'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
