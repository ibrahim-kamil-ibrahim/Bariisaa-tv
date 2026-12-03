import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/shared/icons/nav_3d_icons.dart';

void main() {
  Widget host(Widget child, {bool reduced = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(body: Center(child: child)),
        ),
      );

  testWidgets('renders all 3D nav icons', (tester) async {
    expect(Nav3DType.values.length, 5);
    for (final type in Nav3DType.values) {
      await tester.pumpWidget(
        host(Nav3DIcon(type: type, selected: true)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: type.name);
    }
  });

  testWidgets('tap tick plays an animation and disposes its controller',
      (tester) async {
    final baseline = Nav3DIcon.debugLiveControllers;
    await tester.pumpWidget(
      host(const Nav3DIcon(type: Nav3DType.downloads, selected: true)),
    );
    expect(Nav3DIcon.debugLiveControllers, baseline + 1);

    await tester.pumpWidget(
      host(
        const Nav3DIcon(
          type: Nav3DType.downloads,
          selected: true,
          tapTick: 1,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(Nav3DIcon.debugLiveControllers, baseline);
  });

  testWidgets('reduced motion still renders and settles', (tester) async {
    await tester.pumpWidget(
      host(
        const Nav3DIcon(
          type: Nav3DType.profile,
          selected: true,
          tapTick: 2,
        ),
        reduced: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
