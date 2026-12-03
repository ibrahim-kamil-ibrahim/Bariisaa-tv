import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:naik_mobile/shared/animations/animated_widgets.dart';
import 'package:naik_mobile/shared/icons/app_icons.dart';
import 'package:naik_mobile/shared/icons/kid_icons.dart';

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('AnimatedPressable', () {
    testWidgets('fires onTap and animates scale while pressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AnimatedPressable(
            onTap: () => taps++,
            pressedScale: 0.9,
            child: const SizedBox(width: 100, height: 48, child: Text('Tap me')),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tap me')),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(find.text('Tap me'), findsOneWidget);
    });

    testWidgets('disabled pressable does not fire', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AnimatedPressable(
            enabled: false,
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 48, child: Text('Disabled')),
          ),
        ),
      );
      await tester.tap(find.text('Disabled'));
      await tester.pumpAndSettle();
      expect(taps, 0);
    });
  });

  group('AnimatedFavoriteButton', () {
    testWidgets('switches between outlined and filled hearts', (tester) async {
      await tester.pumpWidget(
        _host(const AnimatedFavoriteButton(isFavorite: false)),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is KidIcon &&
              widget.icon == KidIcons.favorite_border_rounded,
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _host(const AnimatedFavoriteButton(isFavorite: true)),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is KidIcon && widget.icon == KidIcons.favorite_rounded,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is KidIcon &&
              widget.icon == KidIcons.favorite_border_rounded,
        ),
        findsNothing,
      );
    });
  });

  group('AnimatedDownloadButton', () {
    testWidgets('shows progress while downloading', (tester) async {
      await tester.pumpWidget(
        _host(
          const AnimatedDownloadButton(
            state: DownloadVisualState.downloading,
            progress: 0.4,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows completion check when finished', (tester) async {
      await tester.pumpWidget(
        _host(
          const AnimatedDownloadButton(state: DownloadVisualState.completed),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppIcon &&
              widget.icon == AppIcons.check_circle_rounded,
        ),
        findsOneWidget,
      );
    });
  });

  group('AnimatedPrimaryButton', () {
    testWidgets('shows a loading indicator and blocks taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AnimatedPrimaryButton(
            label: 'Pay',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Pay'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 0);
    });

    testWidgets('shows a success check', (tester) async {
      await tester.pumpWidget(
        _host(
          const AnimatedPrimaryButton(label: 'Done', isSuccess: true),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppIcon &&
              widget.icon == AppIcons.check_circle_rounded,
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('FadeSlideIn eventually reveals its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const FadeSlideIn(
          delay: Duration(milliseconds: 20),
          child: Text('Hello'),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    final opacity = tester.widget<FadeTransition>(
      find.byType(FadeTransition).first,
    );
    expect(opacity.opacity.value, 1.0);
    expect(find.text('Hello'), findsOneWidget);
  });
}
