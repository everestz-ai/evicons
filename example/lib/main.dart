import 'package:evicons/evicons.dart';
import 'package:evicons_example/all.g.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Warm the cache before the icons are first shown.
  await EvIconCache.instance.preload(EvIconCache.common);
  runApp(const ExampleApp());
}

/// Root widget of the demo app.
class ExampleApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'evicons demo', home: DemoHome());
  }
}

/// Home screen with the two demo tabs.
class DemoHome extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('evicons'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Files'),
              Tab(text: 'All icons'),
            ],
          ),
        ),
        body: const TabBarView(children: [FilesPage(), AllIconsPage()]),
      ),
    );
  }
}

/// `(name, isExpanded)` pairs shown as folder rows.
const _folders = <(String, bool)>[
  ('lib', true),
  ('src', false),
  ('test', false),
  ('assets', false),
  ('docs', false),
  ('.github', true),
];

/// File names shown as file rows, one per icon kind.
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

/// File-tree rows resolved with [directoryToIcon] and [fileToIcon].
class FilesPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const _SectionHeader('Folders'),
        for (final (name, isExpanded) in _folders)
          ListTile(
            leading: EvIcon(
              directoryToIcon(name, isExpanded: isExpanded),
              size: 22,
            ),
            title: Text(name),
          ),
        const _SectionHeader('Files'),
        for (final name in _files)
          ListTile(
            leading: EvIcon(fileToIcon(name), size: 22),
            title: Text(name),
          ),
      ],
    );
  }
}

/// Small grey label separating the folder and file sections.
class _SectionHeader extends StatelessWidget {
  const new(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(label),
    );
  }
}

/// Grid of every icon in the package.
class AllIconsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: allIcons.length,
      itemBuilder: (context, index) => EvIcon(allIcons[index], size: 28),
    );
  }
}
