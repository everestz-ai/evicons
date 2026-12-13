# evicons — using evicons in a Flutter app

Use this skill whenever a task involves file-tree or folder/file icons
in Flutter: showing an icon for a file or folder name, picking a
Material Icon Theme icon by name, or fixing icons that pop in late,
render blank, or are missing. It covers consuming `evicons` only —
not maintaining or regenerating the package.

## Requirements

- Dart `^3.14.0`, Flutter `>=3.44.0`.
- The package itself depends on `vector_graphics`; icons ship as
  `.vec` assets inside the package. Do not add asset entries for
  evicons in the app's own `pubspec.yaml`.

## Installation

```yaml
dependencies:
  evicons: ^0.1.0
```

```dart
import 'package:evicons/evicons.dart';
```

## Canonical setup — always preload first

Always warm the cache once at startup, before the first frame. Without
this, every icon reserves an empty box and pops in a frame or more
later — the most common evicons bug.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EvIconCache.instance.preload(EvIconCache.common);
  runApp(const MyApp());
}
```

`EvIconCache.common` is the set a file tree shows first (generic file,
collapsed/expanded/root folders). For other known first-screen icons,
preload an explicit list instead of loading icons one by one from
widgets:

```dart
await EvIconCache.instance.preload([
  ...EvIconCache.common,
  fileToIcon('main.dart'),
  MaterialIcons.git,
]);
```

Do not preload all 1,261 icons — that delays startup for icons the
user may never see. `EvIcon` loads anything uncached automatically;
preloading only removes the first-frame gap.

## Showing icons

### By file or folder name (the file-tree case — prefer this)

```dart
EvIcon(fileToIcon('main.dart'));
EvIcon(directoryToIcon('lib', isExpanded: true));
EvIcon(directoryToIcon('/')); // root folder
```

Resolution rules to rely on:

- `fileToIcon`: exact file name → longest known extension → language.
  Case-insensitive (`Main.DART` = `main.dart`; `README.md` differs
  from `notes.md`; `a.d.ts` differs from `a.ts`). Unknown names fall
  back to the generic file icon.
- `directoryToIcon`: case-insensitive folder name; pass
  `isExpanded: true` for expanded rows. `'/'` is the root folder.
  Unknown names fall back to the generic folder icon.

### By icon name (a specific known icon)

```dart
EvIcon(MaterialIcons.git, size: 18);
EvIcon(MaterialIcons.dart);
```

- `MaterialIcons` holds all 1,261 icons as typed constants. Names are
  the upstream icon id with `-` replaced by `_` (`folder-open` →
  `folder_open`).
- Ids starting with a digit are prefixed with `num_`: the `3d` icon
  is `MaterialIcons.num_3d`, never `MaterialIcons.3d`.
- Never guess a constant name. Check IDE completion or the API docs
  for `MaterialIcons.` first; if a name does not exist, the icon is
  not in the 5.41.0 icon set this package ships.
- The common type is `AssetBytesLoader` (re-exported by evicons).
  `EvIcon`, `fileToIcon`, `directoryToIcon`, and `EvIconCache` all
  speak in that type — do not wrap icons in `Image.asset`, pass file
  paths, or use `VectorGraphic` directly.

### Sizing

```dart
EvIcon(icon);                 // IconTheme size, else 24
EvIcon(icon, size: 18);       // explicit logical pixels, square
```

Always pass an explicit `size` inside dense rows (list tiles,
toolbars) instead of inheriting whatever the ambient `IconTheme`
happens to be. Icons rasterize once per pixel size, so mixing many
sizes of the same icon multiplies cache entries.

### File-tree rows (the standard pattern)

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

## Cache behavior worth knowing

- `EvIconCache.instance.load(icon)` decodes one icon;
  `preload(iterable)` decodes many in parallel. Both are safe to call
  repeatedly — cached or in-flight icons are not decoded twice.
- Decoded icons survive widget unmount (LRU-bounded: 512 pictures /
  1024 rasterized images). Scrolling or collapsing a tree never
  re-decodes. There is nothing to dispose and no cache to clear in
  app code.
- A failed load is reported via `FlutterError` and never retried.
  If an icon stays blank, check the error report first instead of
  adding retry loops.
- `EvIconCache.instance.image(icon, pixels)` returns a **cache-owned**
  image: never dispose it, and generally do not call it from app code
  at all — `EvIcon` handles cloning and disposal internally. Avoid
  calling `load`/`preload` from inside `build` in a loop; preload in
  bulk at startup or when a screen's contents become known.

## Bundle size — set expectations correctly

All 1,261 icons (~1.3 MB of `.vec` assets) ship in the app bundle
whenever evicons is a dependency. Flutter does not tree-shake package
assets and there is no per-icon opt-in. Do not promise users that
unused icons can be removed, and do not hand-copy individual `.vec`
files into the app to work around this.

## Widget tests

Icon loading is real async asset work, so widget tests must preload
inside `tester.runAsync` — the pattern the package's own tests use:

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

Without `runAsync`, asset loading stays pending in fake-async test
time and images come back null.

## Common mistakes

- **Forgetting to preload** — icons pop in late. Fix: preload in
  `main()` (above), not in `initState` of the first screen.
- **Inventing constant names** (`MaterialIcons.github`,
  `MaterialIcons.folderOpen`, …) — look the name up; use `fileToIcon`
  when the input is a file name.
- **Passing paths to `EvIcon`** — it takes an `AssetBytesLoader`
  constant or resolver result, never a string path.
- **Using `directoryToIcon` for files or `fileToIcon` for folders** —
  each resolver has its own fallback icons.
- **Disposing cache images or "clearing" the cache** — ownership
  belongs to `EvIconCache`/`EvIcon`; app code does neither.
- **Expecting tree-shaking** — see bundle-size note above.

## Attribution

Icons are derived from Material Icon Theme by Material Extensions
(MIT, © 2025) — see the package's `NOTICE`. Package code is MIT
(`LICENSE`).
