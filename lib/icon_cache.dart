import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:evicons/icon.g.dart';
import 'package:flutter/foundation.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Shared cache of decoded icons used by every 'EvIcon'.
///
/// `VectorGraphic` drops a picture once its last widget unmounts, so a
/// file tree would re-read and re-decode the same icons on every expand
/// or scroll. This cache instead decodes each icon once, keeps it beyond
/// the life of any one widget, and rasterizes it once per pixel size, so
/// drawing an icon is a single image blit.
///
/// Both caches are LRU-bounded: once [maxPictures] decoded pictures or
/// [maxImages] rasterized images are held, the least recently used
/// entries are dropped first.
///
/// ```dart
/// // Warm the icons your first frame needs, before runApp:
/// await EvIconCache.instance.preload(EvIconCache.common);
/// ```
final class EvIconCache {
  new _();

  /// The single shared cache instance.
  static final instance = EvIconCache._();

  /// The icons a file tree typically shows first: the generic file and
  /// the collapsed/expanded/root folder icons.
  static const List<AssetBytesLoader> common = [
    MaterialIcons.file,
    MaterialIcons.folder,
    MaterialIcons.folder_open,
    MaterialIcons.folder_root,
    MaterialIcons.folder_root_open,
  ];

  /// Maximum number of decoded pictures kept. Least recently used
  /// pictures are dropped first.
  static const maxPictures = 512;

  /// Maximum number of rasterized images kept, counting one entry per
  /// icon and pixel size. Least recently used images are dropped first.
  static const maxImages = 1024;

  // Map literals keep insertion order, which makes them LRU queues here:
  // hits are re-inserted at the end, evictions remove from the front.
  final _pictures = <AssetBytesLoader, PictureInfo>{};
  final _images = <(AssetBytesLoader, int), ui.Image>{};
  final _pending = <AssetBytesLoader, Future<void>>{};
  final _failed = <AssetBytesLoader>{};

  /// Decodes [icon] unless it is already cached or pending.
  ///
  /// The returned future completes once the icon can be drawn, or once
  /// loading has failed. A failed icon is reported via
  /// [FlutterError.reportError] and is not retried.
  Future<void> load(AssetBytesLoader icon) {
    if (_pictures.containsKey(icon) || _failed.contains(icon)) {
      return Future.value();
    }
    return _pending[icon] ??= _decode(icon);
  }

  /// Decodes every icon in [icons] that is not cached yet, in parallel.
  ///
  /// Prefer this over calling [load] one icon at a time from widgets:
  /// call it once at startup (or before an icon is first shown) so icons
  /// are ready in the first frame instead of popping in.
  Future<void> preload(Iterable<AssetBytesLoader> icons) {
    return Future.wait(icons.toSet().map(load));
  }

  /// Returns [icon] rasterized to a square of [pixels] physical pixels,
  /// or null until it has been decoded with [load] or [preload].
  ///
  /// The returned image is **owned by this cache — do not dispose it**.
  /// Clone it if you need an image you can hand on or dispose yourself;
  /// `EvIcon` already does this internally.
  ui.Image? image(AssetBytesLoader icon, int pixels) {
    final key = (icon, pixels);
    final cached = _images.remove(key);
    if (cached != null) return _images[key] = cached;
    final picture = _pictures.remove(icon);
    if (picture == null) return null;
    _pictures[icon] = picture;
    final image = _rasterize(picture, pixels);
    _put(_images, key, image, maxImages, (image) => image.dispose());
    return image;
  }

  Future<void> _decode(AssetBytesLoader icon) async {
    try {
      final picture = await vg.loadPicture(icon, null);
      _put(
        _pictures,
        icon,
        picture,
        maxPictures,
        (picture) => picture.picture.dispose(),
      );
    } catch (error, stack) {
      _failed.add(icon);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'evicons',
          context: ErrorDescription('while loading $icon'),
        ),
      );
    } finally {
      // Do not await this: the removed future is this call's own future.
      unawaited(Future.value(_pending.remove(icon)));
    }
  }
}

/// Rasterizes [info] into a centered square of [pixels] × [pixels],
/// preserving the picture's aspect ratio.
ui.Image _rasterize(PictureInfo info, int pixels) {
  final size = info.size;
  final scale = size.isEmpty ? 1.0 : pixels / math.max(size.width, size.height);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..translate(
      (pixels - size.width * scale) / 2,
      (pixels - size.height * scale) / 2,
    )
    ..scale(scale)
    ..drawPicture(info.picture);
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(pixels, pixels);
  } finally {
    picture.dispose();
  }
}

/// Inserts [value] under [key], then evicts least recently used entries
/// (front of the map) until the cache is within [max], disposing each
/// evicted value with [dispose].
void _put<K, V>(
  Map<K, V> cache,
  K key,
  V value,
  int max,
  void Function(V value) dispose,
) {
  cache[key] = value;
  while (cache.length > max) {
    dispose(cache.remove(cache.keys.first) as V);
  }
}
