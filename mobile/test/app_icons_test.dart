import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/shared/icons/animated_icon_button.dart';
import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/icon_gallery_screen.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no Material Icons.* references remain in lib', () {
    final pattern = RegExp(r'(?<![A-Za-z0-9_])Icons\.');
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        final text = entity.readAsStringSync();
        if (pattern.hasMatch(text)) offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('every catalog name exists in both styles and packs an SVG', () async {
    expect(AppIcons.byName.length, 139);
    expect(KidIcons.byName.length, 139);
    expect(AppIcons.byName.keys.toSet(), KidIcons.byName.keys.toSet());

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final declared = manifest.listAssets().toSet();

    // rootBundle.load resolves synchronously in tests, so awaiting it in a
    // tight loop can build a huge synchronous continuation chain. Yield every
    // so often to keep the stack shallow now that parts are checked too.
    var loads = 0;
    Future<void> maybeYield() async {
      if (++loads % 32 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    for (final name in AppIcons.byName.keys) {
      final mono = AppIcons.byName[name]!;
      final kid = KidIcons.byName[name]!;
      final assets = [
        AppIcons.assets[mono.codePoint],
        AppIcons.glyphAssets[mono.codePoint],
        AppIcons.glyphLightAssets[mono.codePoint],
        KidIcons.assets[kid.codePoint],
        KidIcons.glyphAssets[kid.codePoint],
        KidIcons.glyphLightAssets[kid.codePoint],
      ];

      for (final asset in assets) {
        expect(asset, isNotNull, reason: 'brand3d asset for $name');
        expect(declared, contains(asset!.asset), reason: name);
        final data = await rootBundle.load(asset.asset);
        await maybeYield();
        expect(data.lengthInBytes, greaterThan(100), reason: name);
        final svg = String.fromCharCodes(data.buffer.asUint8List());
        expect(svg, startsWith('<svg'), reason: name);
        expect(svg, contains('viewBox="0 0 24 24"'), reason: name);
      }

      final badgeLayers = AppIcons.badgeLayers[mono.codePoint];
      final glyphLayers = AppIcons.glyphLayers[mono.codePoint];
      final lightLayers = AppIcons.glyphLightLayers[mono.codePoint];
      expect(badgeLayers, isNotNull, reason: 'badge layers for $name');
      expect(glyphLayers, isNotNull, reason: 'glyph layers for $name');
      expect(lightLayers, isNotNull, reason: 'light layers for $name');
      expect(badgeLayers!.ordered.length, 3, reason: name);
      expect(glyphLayers!.ordered.length, 2, reason: name);
      expect(lightLayers!.ordered.length, 2, reason: name);

      for (final layers in [badgeLayers, glyphLayers, lightLayers]) {
        for (final part in layers.ordered) {
          expect(declared, contains(part.asset), reason: part.asset);
          final data = await rootBundle.load(part.asset);
          await maybeYield();
          expect(data.lengthInBytes, greaterThan(40), reason: part.asset);
          final svg = String.fromCharCodes(data.buffer.asUint8List());
          expect(svg, startsWith('<svg'), reason: part.asset);
          expect(svg, contains('viewBox="0 0 24 24"'), reason: part.asset);
        }
      }
    }
  });

  testWidgets('AppIcon renders decomposed 3D parts', (tester) async {
    // Inline (24 px) = bare glyph edge + face.
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: AppIcon(AppIcons.add_rounded))),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsNWidgets(2));

    // Large (48 px) = badge edge + face + glyph.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AppIcon(AppIcons.add_rounded, size: 48)),
      ),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap splits the 3D layers apart then rejoins them',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: AppIcon(AppIcons.add_rounded, size: 48)),
        ),
      ),
    );
    await tester.pump();

    Offset topOf(int index) =>
        tester.getTopLeft(find.byType(SvgPicture).at(index));
    final restBase = topOf(0);
    final restGlyph = topOf(2);

    await tester.tap(find.byType(AppIcon));
    await tester.pump();
    // Half of the 460 ms animation is the widest split.
    await tester.pump(const Duration(milliseconds: 230));

    expect(topOf(0).dy, greaterThan(restBase.dy),
        reason: 'base plate sinks');
    expect(topOf(2).dy, lessThan(restGlyph.dy),
        reason: 'badge glyph lifts away');

    await tester.pumpAndSettle();
    expect(topOf(0).dy, closeTo(restBase.dy, 0.001),
        reason: 'layers rejoin');
    expect(topOf(2).dy, closeTo(restGlyph.dy, 0.001),
        reason: 'layers rejoin');
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap fires onTap immediately and disposes its controller',
      (tester) async {
    var taps = 0;
    final baseline = TapAnimatedIcon.debugLiveControllers;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TapAnimatedIcon(
              icon: AppIcons.add_rounded,
              asset: AppIcons.assets[AppIcons.add_rounded.codePoint],
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );

    expect(TapAnimatedIcon.debugLiveControllers, baseline + 1);
    await tester.tap(find.byType(TapAnimatedIcon));
    expect(taps, 1, reason: 'callback must run before the animation');
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    expect(TapAnimatedIcon.debugLiveControllers, baseline);
  });

  testWidgets('dev gallery renders every brand style without errors',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: IconGalleryScreen(devModeOverride: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Badge · large'), findsOneWidget);
    expect(find.text('Glyph · inline'), findsOneWidget);
    expect(find.byType(TapAnimatedIcon), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion still taps once and settles', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Center(
              child: TapAnimatedIcon(
                icon: KidIcons.star_rounded,
                asset: KidIcons.assets[KidIcons.star_rounded.codePoint],
                tinted: false,
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TapAnimatedIcon));
    expect(taps, 1);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
