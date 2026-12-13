---
name: evicons-using
description: >-
  Use when adding or fixing Material Icon Theme file/folder icons in a
  Flutter app with the evicons package: EvIcon, MaterialIcons,
  fileToIcon, directoryToIcon, or EvIconCache preloading.
---

# evicons — end-user guide

For app code consuming `evicons` in Flutter. Covers setup, showing
icons, and the mistakes that cause blank, late, or wrong icons.

## Install

```yaml
dependencies:
  evicons: ^0.1.0
```

Requires Dart `^3.14.0`, Flutter `>=3.44.0`. Nothing else to configure:
the package ships its own `.vec` assets — never add evicons assets to
the app's `pubspec.yaml`, and never pass asset paths to the API.

```dart
import 'package:evicons/evicons.dart';
```

## Setup: preload once, before the first frame

Always do this in `main()`. Skipping it is the #1 cause of icons
popping in a frame late (uncached icons reserve an empty box, then
appear once decoded).

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EvIconCache.instance.preload(EvIconCache.common);
  runApp(const MyApp());
}
```

- `EvIconCache.common` = generic file + collapsed/expanded/root folder.
- For other first-screen icons, preload them explicitly, in bulk:

  ```dart
  await EvIconCache.instance.preload([
    ...EvIconCache.common,
    fileToIcon('main.dart'),
    MaterialIcons.git,
  ]);
  ```

- Do **not** preload all 1,261 icons, and do not call
  `load`/`preload` per-icon inside `build`. Uncached icons load
  automatically; preloading only removes the first-frame gap.

## Show an icon: pick by what you have

| You have | Use |
| --- | --- |
| A file name | `EvIcon(fileToIcon(name))` |
| A folder name | `EvIcon(directoryToIcon(name, isExpanded: expanded))` |
| A specific icon | `EvIcon(MaterialIcons.<name>)` |

```dart
EvIcon(fileToIcon('main.dart'));
EvIcon(directoryToIcon('lib', isExpanded: true));
EvIcon(directoryToIcon('/')); // root folder
EvIcon(MaterialIcons.git, size: 18);
```

Rules:

- `fileToIcon` matches **case-insensitively**: exact name first
  (`README.md` → README icon, not the generic markdown one), then
  longest extension (`.d.ts` beats `.ts`), then language. Unknown →
  generic file icon.
- `directoryToIcon` matches case-insensitively; pass
  `isExpanded: true` for expanded rows; `'/'` is the root folder.
  Unknown → generic folder (expanded variant when requested).
- Never swap the resolvers: `fileToIcon` for folders or
  `directoryToIcon` for files returns the wrong fallback family.

## Finding the right `MaterialIcons` constant

- Names are the upstream id with `-` → `_` (`folder-open` →
  `folder_open`).
- Digit-leading ids get a `num_` prefix: `3d` → `MaterialIcons.num_3d`.
- Never guess names (`MaterialIcons.github`, `MaterialIcons.folderOpen`
  do not exist). Use IDE completion on `MaterialIcons.` or the API
  docs. If a constant does not exist, that icon is not in the shipped
  5.41.0 set — fall back to a resolver result instead of inventing one.
- The shared type is `AssetBytesLoader` (re-exported by evicons).
  `EvIcon` takes a constant or resolver result — never a string path,
  and never wrap it in `Image.asset`/`VectorGraphic`.

## Sizing

```dart
EvIcon(icon, size: 22); // square, logical pixels — prefer explicit
EvIcon(icon);           // ambient IconTheme size, else 24
```

Pass explicit `size` in rows/toolbars instead of inheriting the
ambient theme. Reuse few sizes per icon: rasterization is cached per
pixel size.

## Standard file-tree pattern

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

`EvIcon` is decorative (no semantics). Wrap it in `Semantics` when a
screen reader should announce it.

## Cache rules

- `EvIconCache.instance.load(icon)` / `.preload(icons)`: idempotent,
  parallel, safe to repeat. Icons survive widget unmount (LRU: 512
  pictures / 1024 images) — scrolling never re-decodes. Nothing to
  dispose or clear in app code.
- Failed loads are reported via `FlutterError` and **never retried**.
  Blank icon → read the error report; do not add retry loops.
- `EvIconCache.instance.image(icon, pixels)` returns a cache-owned
  image: never dispose it, and normally never call it — `EvIcon`
  clones/disposes correctly internally.

## Widget tests

Preload inside `tester.runAsync` (asset loading is real async work;
fake-async time leaves images null otherwise):

```dart
testWidgets('icon paints', (tester) async {
  await tester.runAsync(
    () => EvIconCache.instance.preload(EvIconCache.common),
  );
  await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.folder)));
  final image = tester.widget<RawImage>(find.byType(RawImage)).image;
  expect(image, isNotNull);
});
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Icons pop in late | Preload in `main()` (above), not in `initState` |
| Blank box forever | Check the `FlutterError` load report; failures are not retried |
| Wrong icon for a file | Matching is name → longest extension → language; check the exact name/extension, case does not matter |
| Compile error on a constant | Name does not exist — look it up; watch `num_` and `_` rules |
| App bundle grew ~1.3 MB | Expected: all 1,261 icons always ship; Flutter cannot tree-shake package assets |

## Attribution

Icons derived from Material Icon Theme by Material Extensions (MIT,
© 2025; see package `NOTICE`). Package code MIT (`LICENSE`).
