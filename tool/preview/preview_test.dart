// Regenerates doc/preview-*.png:
//   flutter test tool/preview/preview_test.dart --update-goldens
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
  final half = (_files.length + 1) ~/ 2;
  return Scaffold(
    backgroundColor: Colors.black,
    body: Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Header('Folders'),
                for (final (name, isExpanded) in _folders)
                  _Row(
                    name,
                    directoryToIcon(name, isExpanded: isExpanded),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 36),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Header('Files'),
                for (final name in _files.sublist(0, half))
                  _Row(name, fileToIcon(name)),
              ],
            ),
          ),
          const SizedBox(width: 36),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Header(''),
                for (final name in _files.sublist(half))
                  _Row(name, fileToIcon(name)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const new(this.label, this.icon);

  final String label;
  final AssetBytesLoader icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          EvIcon(icon, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _iconsPreview() {
  final tiles = <Widget>[
    for (final name in _gridFiles) _tile(name, fileToIcon(name)),
    for (final (label, icon) in _gridDirect) _tile(label, icon),
  ];
  return Scaffold(
    backgroundColor: Colors.black,
    body: GridView.count(
      crossAxisCount: 9,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.45,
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
      padding: const EdgeInsets.only(bottom: 6),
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

/// Loads Roboto (SDK-bundled, else system fonts): `flutter test`
/// otherwise renders text as Ahem boxes.
Future<void> _loadPreviewFont() async {
  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    // .../bin/cache/artifacts/engine/<os>/flutter_tester -> SDK root.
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
      const Size(920, 310),
      '../../doc/preview-files.png',
    );
    await _capture(
      tester,
      _iconsPreview(),
      const Size(980, 330),
      '../../doc/preview-icons.png',
    );
  });
}
