import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../platform/windows_wallpaper_bytes_stub.dart'
    if (dart.library.io) '../platform/windows_wallpaper_bytes_io.dart';

/// Paints the Windows backdrop material behind [child].
///
/// DWM paints Mica/Acrylic behind the top level window, and the Flutter view
/// is a child window that covers that whole area. Whenever the host drops the
/// system brush -- virtual display adapters, remote sessions, or any custom
/// frame where the extended DWM frame finds no material to sample -- the window
/// reads as one flat opaque surface even though the native backdrop
/// negotiation reported success. This widget paints the same material on the
/// Flutter side: the desktop wallpaper decoded once at a reduced resolution and
/// scaled up behind a blur. Windows 11 Mica and Acrylic are wallpaper-derived
/// materials, so the result matches what the system brush would have painted.
///
/// Only the app's root background layer is wrapped. Cards, buttons, menus,
/// dialogs and pushed pages keep painting their own opaque surfaces above it.
class WindowsBackdropMaterial extends StatefulWidget {
  const WindowsBackdropMaterial({
    super.key,
    required this.wallpaperPath,
    required this.child,
  });

  /// Absolute path of the wallpaper, or null when the desktop has none.
  final String? wallpaperPath;

  final Widget child;

  @override
  State<WindowsBackdropMaterial> createState() =>
      _WindowsBackdropMaterialState();
}

/// Decoding a wallpaper costs more than a frame, and the theme rebuilds while
/// the shell animates, so the decoded image is memoized per path.
final Map<String, Future<ui.Image?>> _wallpaperCache =
    <String, Future<ui.Image?>>{};

Future<ui.Image?> _decodeWallpaper(String path) {
  return _wallpaperCache.putIfAbsent(path, () async {
    try {
      final bytes = await loadWindowsWallpaperBytes(path);
      if (bytes == null || bytes.isEmpty) return null;
      // Decoding straight to a small target width bounds the memory cost and
      // yields the low frequency image an acrylic blur is made of.
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      codec.dispose();
      return image;
    } catch (_) {
      // A wallpaper the platform cannot decode simply leaves the theme's own
      // surfaces in place.
      return null;
    }
  });
}

class _WindowsBackdropMaterialState extends State<WindowsBackdropMaterial> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant WindowsBackdropMaterial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wallpaperPath != widget.wallpaperPath) _load();
  }

  Future<void> _load() async {
    final path = widget.wallpaperPath;
    if (path == null) return;
    final image = await _decodeWallpaper(path);
    if (!mounted || image == null) return;
    setState(() => _image = image);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: IgnorePointer(
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: ImageFiltered(
                  // Blurring the decoded thumbnail keeps the filter cost tied
                  // to the thumbnail; the scale-up finishes the acrylic.
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: 10,
                    sigmaY: 10,
                    tileMode: ui.TileMode.clamp,
                  ),
                  child: RawImage(
                    image: image,
                    width: image.width.toDouble(),
                    height: image.height.toDouble(),
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
