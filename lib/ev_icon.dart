import 'dart:async';
import 'dart:ui' as ui;

import 'package:evicons/icon_cache.dart';
import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Displays one [icon], drawn in the same frame when it is in
/// [EvIconCache]; otherwise an empty box of the same size is reserved
/// until it decodes. Preload with [EvIconCache.preload] to avoid it.
class EvIcon extends StatefulWidget {
  /// Creates an [EvIcon] displaying [icon] at [size] logical pixels.
  const new(this.icon, {super.key, this.size});

  /// A `MaterialIcons` constant, or from `fileToIcon`/`directoryToIcon`.
  final AssetBytesLoader icon;

  /// Square size in logical pixels. Defaults to [IconTheme] size, then 24.
  final double? size;

  @override
  State<EvIcon> createState() => _EvIconState();
}

class _EvIconState extends State<EvIcon> {
  AssetBytesLoader? _loading;

  // Owned by this state; never dispose the cache's own image.
  ui.Image? _shown;
  AssetBytesLoader? _shownIcon;
  int? _shownPixels;

  @override
  void initState() {
    super.initState();
    _ensureLoaded(widget.icon);
  }

  @override
  void didUpdateWidget(EvIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.icon != widget.icon) {
      if (_loading == oldWidget.icon) _loading = null;
      _dropShown();
      _ensureLoaded(widget.icon);
    }
  }

  @override
  void dispose() {
    _shown?.dispose();
    _shown = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size ?? IconTheme.of(context).size ?? 24;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1 << 30);
    final cached = EvIconCache.instance.image(widget.icon, pixels);
    final image = cached == null ? null : _cloneFor(cached, pixels);
    return RawImage(image: image, width: size, height: size);
  }

  ui.Image _cloneFor(ui.Image cached, int pixels) {
    if (_shown != null && _shownIcon == widget.icon && _shownPixels == pixels) {
      return _shown!;
    }
    final clone = cached.clone();
    _dropShown();
    _shown = clone;
    _shownIcon = widget.icon;
    _shownPixels = pixels;
    return clone;
  }

  void _dropShown() {
    final shown = _shown;
    _shown = null;
    _shownIcon = null;
    _shownPixels = null;
    if (shown != null) {
      // The old RawImage may still paint this clone; dispose next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => shown.dispose());
    }
  }

  void _ensureLoaded(AssetBytesLoader icon) {
    if (_loading == icon) return;
    _loading = icon;
    unawaited(_load(icon));
  }

  Future<void> _load(AssetBytesLoader icon) async {
    try {
      await EvIconCache.instance.load(icon);
    } finally {
      if (_loading == icon) _loading = null;
      if (mounted && widget.icon == icon) setState(() {});
    }
  }
}
