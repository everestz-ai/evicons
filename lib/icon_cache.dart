import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:evicons/icon.g.dart';
import 'package:flutter/foundation.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Decode cache shared by all `EvIcon`s.
///
/// Unlike `VectorGraphic`, pictures survive widget unmount, so an icon
/// is decoded once and rasterized once per pixel size. Both caches are
/// LRU-bounded ([maxPictures] / [maxImages]).
final class EvIconCache {
  new _();

  /// The single shared cache instance.
  static final instance = EvIconCache._();

  /// Generic file and folder icons shown first by most file trees.
  static const List<AssetBytesLoader> common = [
    MaterialIcons.file,
    MaterialIcons.folder,
    MaterialIcons.folder_open,
    MaterialIcons.folder_root,
    MaterialIcons.folder_root_open,
  ];

  /// Max decoded pictures kept (LRU).
  static const maxPictures = 512;

  /// Max rasterized images kept, per icon and pixel size (LRU).
  static const maxImages = 1024;

  // Insertion-ordered maps double as LRU queues (hits re-insert).
  final _pictures = <AssetBytesLoader, PictureInfo>{};
  final _images = <(AssetBytesLoader, int), ui.Image>{};
  final _pending = <AssetBytesLoader, Future<void>>{};
  final _failed = <AssetBytesLoader>{};

  /// Decodes [icon] unless cached or pending. Failures are reported
  /// via [FlutterError.reportError] and never retried.
  Future<void> load(AssetBytesLoader icon) {
    if (_pictures.containsKey(icon) || _failed.contains(icon)) {
      return Future.value();
    }
    return _pending[icon] ??= _decode(icon);
  }

  /// Decodes all uncached [icons] in parallel. Call once at startup.
  Future<void> preload(Iterable<AssetBytesLoader> icons) {
    return Future.wait(icons.toSet().map(load));
  }

  /// [icon] rasterized to [pixels]×[pixels], or null until decoded.
  /// Cache-owned: do not dispose; clone to hand on.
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
      // Not awaited: this future is our own.
      unawaited(Future.value(_pending.remove(icon)));
    }
  }
}

/// Center-fits [info] into a [pixels]×[pixels] square.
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

/// Inserts [value], evicting+disposing LRU entries past [max].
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
