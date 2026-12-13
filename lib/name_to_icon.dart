import 'package:evicons/language_map.dart';
import 'package:evicons/rules.g.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Icon for file [name], case-insensitive like VS Code: exact name,
/// then longest extension (`.d.ts` beats `.ts`), then language.
/// Unknown names fall back to the generic file icon.
AssetBytesLoader fileToIcon(String name) {
  final lower = name.toLowerCase();
  return fileNames[lower] ??
      _longestExtension(lower, fileExtensions) ??
      languageIds[filenameToLanguageId[lower] ??
          _longestExtension(lower, extensionToLanguageId)] ??
      file;
}

/// Icon for directory [name], case-insensitive. `'/'` is the root
/// folder; unknown names fall back to the generic folder.
AssetBytesLoader directoryToIcon(String name, {bool isExpanded = false}) {
  if (name == '/') {
    return isExpanded ? rootFolderExpanded : rootFolder;
  }
  final lower = name.toLowerCase();
  return isExpanded
      ? folderNamesExpanded[lower] ?? folderExpanded
      : folderNames[lower] ?? folder;
}

/// Longest suffix of [name] present in [extensions]: try each dot
/// left-to-right, one lookup per dot.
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
