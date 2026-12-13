// Captures the README preview images through the real EvIcon pipeline.
//
// Run from the package root:
//   flutter test tool/preview/preview_test.dart --update-goldens
//
// The PNGs land in doc/preview-files.png and doc/preview-icons.png.
import 'dart:io';

import 'package:evicons/evicons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _folders = <(String, bool)>[
  ('lib', true),
  ('src', false),
  ('test', false),
  ('assets', false),
  ('docs', false),
  ('.github', true),
];

const _files = <String>[
  'main.dart',
  'pubspec.yaml',
  'pubspec.lock',
  'README.md',
  'CHANGELOG.md',
  'package.json',
  'Cargo.toml',
  'app.py',
  'Dockerfile',
  '.gitignore',
  'screenshot.png',
  'image.svg',
  'theme.mp3',
  'notes.txt',
];

const _gridFiles = <String>[
  'main.dart',
  'app.py',
  'app.js',
  'app.ts',
  'main.rs',
  'main.go',
  'Main.java',
  'main.c',
  'index.html',
  'style.css',
  'data.json',
  'config.yaml',
  'config.toml',
  'data.xml',
  'README.md',
  'notes.txt',
  'image.png',
  'photo.svg',
  'song.mp3',
  'video.mp4',
  'archive.zip',
  '.gitignore',
  'Dockerfile',
  'package.json',
];

const _gridDirect = <(String, AssetBytesLoader)>[
  ('git', MaterialIcons.git),
  ('folder', MaterialIcons.folder),
  ('folder-open', MaterialIcons.folder_open),
  ('folder-root', MaterialIcons.folder_root),
  ('folder-src', MaterialIcons.folder_src),
  ('settings', MaterialIcons.settings),
  ('database', MaterialIcons.database),
  ('lock', MaterialIcons.lock),
  ('npm', MaterialIcons.npm),
  ('docker', MaterialIcons.docker),
  ('react', MaterialIcons.react),
  ('vue', MaterialIcons.vue),
];

Future<void> _capture(
  WidgetTester tester,
  Widget home,
  Size logicalSize,
  String goldenPath,
) async {
  tester.view.devicePixelRatio = 2.0;
  tester.view.physicalSize = Size(
    logicalSize.width * 2,
    logicalSize.height * 2,
  );
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.black),
      ),
      home: home,
    ),
  );
  await tester.pump();
  for (final widget in tester.widgetList<RawImage>(find.byType(RawImage))) {
    expect(widget.image, isNotNull, reason: 'preview icon must be decoded');
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(goldenPath));
}

Widget _filesPreview() {
  return Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      title: const Text('evicons'),
    ),
    body: ListView(
      children: [
        const _Header('Folders'),
        for (final (name, isExpanded) in _folders)
          ListTile(
            leading: EvIcon(
              directoryToIcon(name, isExpanded: isExpanded),
              size: 24,
            ),
            title: Text(name),
          ),
        const _Header('Files'),
        for (final name in _files)
          ListTile(
            leading: EvIcon(fileToIcon(name), size: 24),
            title: Text(name),
          ),
      ],
    ),
  );
}

Widget _iconsPreview() {
  final tiles = <Widget>[
    for (final name in _gridFiles) _tile(name, fileToIcon(name)),
    for (final (label, icon) in _gridDirect) _tile(label, icon),
  ];
  return Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      title: const Text('evicons — popular icons'),
    ),
    body: GridView.count(
      crossAxisCount: 6,
      padding: const EdgeInsets.all(12),
      mainAxisSpacing: 10,
      crossAxisSpacing: 6,
      children: tiles,
    ),
  );
}

Widget _tile(String label, AssetBytesLoader icon) {
  return Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      EvIcon(icon, size: 32),
      const SizedBox(height: 4),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10),
      ),
    ],
  );
}

class _Header extends StatelessWidget {
  const new(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Loads a real font for the capture.
///
/// `flutter test` otherwise renders text in the Ahem test font (one box
/// per glyph). Roboto ships with the Flutter SDK under
/// `bin/cache/artifacts/material_fonts/`; fall back to common system
/// fonts so the tool still works outside a standard SDK layout.
Future<void> _loadPreviewFont() async {
  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    // resolvedExecutable is .../bin/cache/artifacts/engine/<os>/flutter_tester
    '${File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path}/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    'C:/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final bytes = await file.readAsBytes();
    final loader = FontLoader('Roboto')
      ..addFont(Future.syncValue(ByteData.sublistView(bytes)));
    await loader.load();
    return;
  }
}

void main() {
  testWidgets('capture README previews', (tester) async {
    await tester.runAsync(_loadPreviewFont);
    final icons = <AssetBytesLoader>{
      ...EvIconCache.common,
      for (final (name, _) in _folders) directoryToIcon(name),
      for (final (name, _) in _folders) directoryToIcon(name, isExpanded: true),
      for (final name in _files) fileToIcon(name),
      for (final name in _gridFiles) fileToIcon(name),
      for (final (_, icon) in _gridDirect) icon,
    };
    await tester.runAsync(() => EvIconCache.instance.preload(icons));

    await _capture(
      tester,
      _filesPreview(),
      const Size(420, 1280),
      '../../doc/preview-files.png',
    );
    await _capture(
      tester,
      _iconsPreview(),
      const Size(680, 760),
      '../../doc/preview-icons.png',
    );
  });
}
