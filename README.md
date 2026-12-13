# evicons

File and folder icons from [Material Icon Theme](https://github.com/material-extensions/vscode-material-icon-theme)
for Flutter file trees — with VS Code-style name matching, a shared
decode cache, and preloading so icons never pop in while scrolling.

![File-tree rows with folder and file icons resolved by name](doc/preview-files.png)

## Features

- **All 1,261 Material Icon Theme icons** as typed constants
  (`MaterialIcons.git`, `MaterialIcons.dart`, …) plus VS Code-style
  resolution from a file or folder name.
- **Case-insensitive matching, like VS Code**: exact file name, then
  longest known extension, then language (`README.md` ≠ `notes.md`,
  `a.d.ts` ≠ `a.ts`).
- **Decoded once, kept forever**: an LRU cache (512 pictures / 1024
  rasterized images) survives widget unmount, so expanding or scrolling
  a tree never re-reads or re-decodes an icon.
- **Preloadable**: warm the cache once at startup and icons paint in
  their first frame.

## Installation

```yaml
dependencies:
  evicons: ^0.1.0
```

Requires Dart `^3.14.0` and Flutter `>=3.44.0`.

## Quick start

```dart
import 'package:evicons/evicons.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Warm the cache before the first frame so icons do not pop in.
  await EvIconCache.instance.preload(EvIconCache.common);

  runApp(const MyApp());
}
```

Then use icons anywhere in your widget tree:

```dart
EvIcon(MaterialIcons.git, size: 18);
EvIcon(fileToIcon('main.dart'));
EvIcon(directoryToIcon('lib', isExpanded: true));
```

`EvIcon.size` falls back to the ambient `IconTheme` size, then to 24.
An icon that is not cached yet reserves its space and appears once it
has been decoded.

## Building a file tree

```dart
ListView(
  children: [
    for (final (name, isExpanded) in folders)
      ListTile(
        leading: EvIcon(
          directoryToIcon(name, isExpanded: isExpanded),
          size: 22,
        ),
        title: Text(name),
      ),
    for (final name in files)
      ListTile(
        leading: EvIcon(fileToIcon(name), size: 22),
        title: Text(name),
      ),
  ],
)
```

`directoryToIcon('/')` returns the root-folder icon. Unknown files fall
back to the generic file icon, unknown folders to the generic folder.

## Popular icons

![Grid of popular evicons icons with file name labels](doc/preview-icons.png)

## Finding an icon by name

Every icon is a constant on `MaterialIcons`, named after its upstream
icon id with `-` replaced by `_`. If an icon id starts with a digit it
is prefixed with `num_`, so the `3d` icon is `MaterialIcons.num_3d`.

Browse the API documentation or your IDE's completion for
`MaterialIcons.` — do not guess names, and prefer `fileToIcon(name)`
when you have a file name rather than an icon.

## API

| Member | What it does |
| --- | --- |
| `EvIcon(icon, {size})` | Displays one icon; caches, clones and disposes correctly |
| `MaterialIcons` | All 1,261 icons as typed `AssetBytesLoader` constants |
| `fileToIcon(name)` | File name → icon (name → extension → language) |
| `directoryToIcon(name, isExpanded:)` | Folder name → icon; `'/'` is the root |
| `EvIconCache.instance` | Shared cache: `load`, `preload`, LRU bounds |

## Performance and bundle size

- All 1,261 icons ship in your app's assets (~1.3 MB). Flutter does not
  tree-shake package assets, so there is no per-icon opt-in: pick
  constants by name, but the full set always travels with the app.
- `EvIconCache` decodes each icon once and keeps it after the widgets
  showing it unmount. Icons are rasterized once per pixel size, so each
  one is drawn as a single image blit. Both caches evict the least
  recently used entries first (512 pictures / 1024 images).
- Name lookups use `const` maps with lowercase keys; an extension
  lookup costs one map read per dot in the name.
- `preload` only the icons your first screens actually show (start
  with `EvIconCache.common`) — preloading everything delays startup.

## Troubleshooting

- **Icons appear a frame late / pop in**: preload them before showing
  them, as in the quick start. Loading is async by nature; the widget
  reserves the right space meanwhile.
- **Blank box that never fills**: load failures are reported through
  `FlutterError` and are not retried automatically. Check that the
  asset loaded (for example in tests, use `tester.runAsync` — see the
  package tests for the pattern).
- **Wrong icon for a file**: matching is exact name → longest
  extension → language, case-insensitive. `fileToIcon('a.DTS')` and
  `fileToIcon('a.d.ts')` resolve the same way.

## Example app

```bash
cd example
flutter pub get
flutter run -d chrome
```

The Files tab shows folder/file rows; the All icons tab grids every
icon in the package.

## Development

Icons come from [material-icon-theme](https://www.npmjs.com/package/material-icon-theme),
pinned exactly in `js/package.json` (currently `5.41.0`). The SVGs are
[compiled](https://pub.dev/packages/vector_graphics_compiler) to
`.vec`, and the generator in `js/` (Bun + TypeScript) produces the
Dart sources. Generated files are committed — never hand-edit
`lib/icon.g.dart`, `lib/rules.g.dart`, `lib/language_id.g.dart`,
`assets/icons/*.vec`, or `example/lib/all.g.dart`
(`lib/language_map.dart` is handwritten).

```bash
flutter pub get                    # provides vector_graphics_compiler
cd js
bun install --frozen-lockfile      # exact locked versions (bun.lock)
bun run start                      # one-shot regeneration
# or: bun run dev                  # watch mode while developing
```

To update the icon set: bump the exact `material-icon-theme` version
in `js/package.json`, run `bun install` to refresh `bun.lock`, run
`bun run start`, and review the generated diff — upstream icon
additions/removals change the `MaterialIcons` API surface, so note
removals in `CHANGELOG.md`. The `vector_graphics` runtime and
`vector_graphics_compiler` dev dependency must move together; bumping
either requires regenerating all `.vec` assets. Never commit
`js/node_modules/`, `js/dist/`, or `js/logs/` (gitignored).

Regenerate the README previews after icon or example changes:

```bash
flutter test tool/preview/preview_test.dart --update-goldens
```

Verify before publishing:

```bash
flutter pub get
flutter analyze
flutter test
cd example && flutter pub get && flutter analyze
flutter pub publish --dry-run
```

## License

MIT for this package's code (see [LICENSE](LICENSE)). Icon assets are
derived from Material Icon Theme by Material Extensions under the MIT
License — see [NOTICE](NOTICE).
