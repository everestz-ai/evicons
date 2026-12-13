import 'package:evicons/language_map.dart';
import 'package:evicons/rules.g.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Returns the icon for a file named [name], matched case-insensitively
/// like VS Code.
///
/// Resolution order:
///
/// 1. Exact file name (e.g. `README.md`, `.gitignore`).
/// 2. Longest known extension (e.g. `.d.ts` wins over `.ts`).
/// 3. Language inferred from the file name or its extension.
///
/// Anything unknown falls back to the generic file icon.
///
/// ```dart
/// EvIcon(fileToIcon('main.dart')); // Dart icon
/// EvIcon(fileToIcon('README.md')); // README icon
/// EvIcon(fileToIcon('archive.tar.gz')); // matched by longest extension
/// ```
AssetBytesLoader fileToIcon(String name) {
  final lower = name.toLowerCase();
  return fileNames[lower] ??
      _longestExtension(lower, fileExtensions) ??
      languageIds[filenameToLanguageId[lower] ??
          _longestExtension(lower, extensionToLanguageId)] ??
      file;
}

/// Returns the icon for a directory named [name], matched
/// case-insensitively like VS Code.
///
/// Set [isExpanded] on folders shown in their expanded state. A [name]
/// of `'/'` returns the root folder icon. Unknown names fall back to
/// the generic folder icon (or its expanded variant).
///
/// ```dart
/// EvIcon(directoryToIcon('lib', isExpanded: true));
/// EvIcon(directoryToIcon('/')); // root folder
/// ```
AssetBytesLoader directoryToIcon(String name, {bool isExpanded = false}) {
  if (name == '/') {
    return isExpanded ? rootFolderExpanded : rootFolder;
  }
  final lower = name.toLowerCase();
  return isExpanded
      ? folderNamesExpanded[lower] ?? folderExpanded
      : folderNames[lower] ?? folder;
}

/// Finds the entry whose key is the longest suffix of [name] present in
/// [extensions].
///
/// Extension keys start with a dot, so the longest match is the suffix
/// starting at the leftmost dot that has an entry: one map lookup per
/// dot in [name].
V? _longestExtension<V>(String name, Map<String, V> extensions) {
  for (
    var dot = name.indexOf('.');
    dot != -1;
    dot = name.indexOf('.', dot + 1)
  ) {
    final match = extensions[name.substring(dot)];
    if (match != null) return match;
  }
  return null;
}
