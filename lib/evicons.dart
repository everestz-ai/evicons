/// Material Icon Theme file/folder icons for Flutter.
///
/// VS Code-style name matching (`fileToIcon`, `directoryToIcon`) over
/// the 1,261 icons in `MaterialIcons`, rendered by `EvIcon` through a
/// shared decode cache (`EvIconCache`).
///
/// ```dart
/// import 'package:evicons/evicons.dart';
///
/// await EvIconCache.instance.preload(EvIconCache.common);
/// EvIcon(MaterialIcons.git, size: 18);
/// EvIcon(fileToIcon('main.dart'));
/// EvIcon(directoryToIcon('lib', isExpanded: true));
/// ```
library;

export 'package:vector_graphics/vector_graphics.dart' show AssetBytesLoader;

export 'ev_icon.dart';
export 'icon.g.dart';
export 'icon_cache.dart';
export 'name_to_icon.dart';
