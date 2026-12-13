import 'package:evicons/evicons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'names resolve case-insensitively by name, extension, then language',
    () {
      expect(fileToIcon('README.md'), fileToIcon('readme.md'));
      expect(fileToIcon('README.md'), isNot(fileToIcon('notes.md')));
      expect(fileToIcon('main.dart'), MaterialIcons.dart);
      expect(fileToIcon('Main.DART'), MaterialIcons.dart);
      expect(fileToIcon('a.d.ts'), isNot(fileToIcon('a.ts')));
      expect(fileToIcon('no_extension_here'), MaterialIcons.file);
      expect(directoryToIcon('LIB'), directoryToIcon('lib'));
      expect(directoryToIcon('unknown-dir'), MaterialIcons.folder);
      expect(
        directoryToIcon('unknown-dir', isExpanded: true),
        MaterialIcons.folder_open,
      );
      expect(directoryToIcon('/'), MaterialIcons.folder_root);
      expect(
        directoryToIcon('/', isExpanded: true),
        MaterialIcons.folder_root_open,
      );
    },
  );

  testWidgets('a preloaded icon paints in its first frame', (tester) async {
    await tester.runAsync(
      () => EvIconCache.instance.preload(EvIconCache.common),
    );
    await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.folder)));
    final image = tester.widget<RawImage>(find.byType(RawImage)).image;
    expect(image, isNotNull);
    expect(image!.width, 24 * tester.view.devicePixelRatio);
  });

  testWidgets('an icon that is not cached appears once decoded', (
    tester,
  ) async {
    await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.git)));
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNull);
    await tester.runAsync(() => EvIconCache.instance.load(MaterialIcons.git));
    await tester.pump();
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });

  testWidgets('switching icons swaps the image and survives disposal', (
    tester,
  ) async {
    await tester.runAsync(
      () => EvIconCache.instance.preload([
        MaterialIcons.folder,
        MaterialIcons.git,
      ]),
    );
    Widget tree(AssetBytesLoader icon) => Center(child: EvIcon(icon, size: 20));

    await tester.pumpWidget(tree(MaterialIcons.folder));
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);

    // Same widget position, new icon: state updates in place.
    await tester.pumpWidget(tree(MaterialIcons.git));
    await tester.pump();
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);

    // Switching back must still paint: the first widget's disposal of its
    // clone must not have disposed the cache-owned image.
    await tester.pumpWidget(tree(MaterialIcons.folder));
    await tester.pump();
    final image = tester.widget<RawImage>(find.byType(RawImage)).image;
    expect(image, isNotNull);
    expect(image!.width, 20 * tester.view.devicePixelRatio);
  });

  testWidgets('changing size re-rasterizes at the new pixel size', (
    tester,
  ) async {
    await tester.runAsync(
      () => EvIconCache.instance.load(MaterialIcons.folder),
    );
    await tester.pumpWidget(
      const Center(child: EvIcon(MaterialIcons.folder, size: 24)),
    );
    expect(
      tester.widget<RawImage>(find.byType(RawImage)).image!.width,
      24 * tester.view.devicePixelRatio,
    );

    await tester.pumpWidget(
      const Center(child: EvIcon(MaterialIcons.folder, size: 48)),
    );
    await tester.pump();
    expect(
      tester.widget<RawImage>(find.byType(RawImage)).image!.width,
      48 * tester.view.devicePixelRatio,
    );
  });

  testWidgets('unmounting while loading does not setState after dispose', (
    tester,
  ) async {
    // MaterialIcons.python is not loaded by any other test in this file.
    await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.python)));
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => EvIconCache.instance.load(MaterialIcons.python),
    );
    await tester.pump();
    expect(find.byType(RawImage), findsNothing);
  });

  testWidgets('unmounting one EvIcon leaves the cached icon reusable', (
    tester,
  ) async {
    await tester.runAsync(
      () => EvIconCache.instance.load(MaterialIcons.folder),
    );
    await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.folder)));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const Center(child: EvIcon(MaterialIcons.folder)));
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });
}
