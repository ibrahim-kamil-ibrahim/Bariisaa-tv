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

    for (final name in AppIcons.byName.keys) {
      final mono = AppIcons.byName[name]!;
      final kid = KidIcons.byName[name]!;
      final monoAsset = AppIcons.assets[mono.codePoint];
      final kidAsset = KidIcons.assets[kid.codePoint];

      expect(monoAsset, isNotNull, reason: 'mono asset for $name');
      expect(kidAsset, isNotNull, reason: 'kids asset for $name');
      expect(declared, contains(monoAsset!.asset), reason: name);
      expect(declared, contains(kidAsset!.asset), reason: name);

      final monoData = await rootBundle.load(monoAsset.asset);
      final kidData = await rootBundle.load(kidAsset.asset);
      expect(monoData.lengthInBytes, greaterThan(100), reason: name);
      expect(kidData.lengthInBytes, greaterThan(100), reason: name);

      final monoSvg = String.fromCharCodes(
        monoData.buffer.asUint8List(),
      );
      expect(monoSvg, startsWith('<svg'), reason: name);
      expect(monoSvg, contains('viewBox="0 0 24 24"'), reason: name);
    }
  });

  testWidgets('AppIcon renders the SVG asset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: AppIcon(AppIcons.add_rounded))),
    );
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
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

  testWidgets('dev gallery renders both styles without errors', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: IconGalleryScreen(devModeOverride: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Mono'), findsOneWidget);
    expect(find.text('Kids'), findsOneWidget);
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
