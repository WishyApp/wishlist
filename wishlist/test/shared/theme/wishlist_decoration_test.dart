import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/widgets/snowfall.dart';
import 'package:wishlist/shared/theme/widgets/snowflake_pattern_painter.dart';
import 'package:wishlist/shared/theme/widgets/wishlist_background.dart';
import 'package:wishlist/shared/theme/wishlist_decoration.dart';

void main() {
  group('WishlistDecoration.of', () {
    test('gives the snowflakes to the Christmas color', () {
      expect(
        WishlistDecoration.of(AppColors.christmas),
        WishlistDecoration.snowflakes,
      );
    });

    test('keeps the waves for plain colors and unknown hex values', () {
      for (final color in [...AppColors.plainColors, const Color(0xFF123456)]) {
        expect(WishlistDecoration.of(color), WishlistDecoration.waves);
      }
    });

    test('reads the theme back from the hex stored in the database', () {
      final stored = AppColors.getHexValue(AppColors.christmas);

      expect(
        WishlistDecoration.of(AppColors.getColorFromHexValue(stored)),
        WishlistDecoration.snowflakes,
      );
    });
  });

  test('a new wishlist never gets the Christmas theme at random', () {
    for (var i = 0; i < 200; i++) {
      expect(
        WishlistDecoration.of(AppColors.getRandomColor()),
        WishlistDecoration.waves,
      );
    }
  });

  group('WishlistBackground', () {
    Future<void> pump(
      WidgetTester tester,
      Color color, {
      bool snowOnOpen = false,
      bool reduceMotion = false,
    }) {
      return tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: MaterialApp(
            home: Center(
              child: SizedBox(
                width: 390,
                height: 70,
                child: WishlistBackground(
                  backgroundColor: color,
                  snowOnOpen: snowOnOpen,
                  child: const Text('Noël'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final snowflakePattern = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is SnowflakePatternPainter,
    );

    final snowPaint = find.descendant(
      of: find.byType(Snowfall),
      matching: find.byType(CustomPaint),
    );

    testWidgets('paints snowflakes instead of the waves', (tester) async {
      await pump(tester, AppColors.christmas);

      expect(snowflakePattern, findsOneWidget);
      expect(find.byType(Snowfall), findsNothing);
    });

    testWidgets('keeps the waves for a plain color', (tester) async {
      await pump(tester, AppColors.blue, snowOnOpen: true);

      expect(snowflakePattern, findsNothing);
      expect(find.byType(Snowfall), findsNothing);
    });

    testWidgets('lets it snow, fades out, then schedules no more frame', (
      tester,
    ) async {
      await pump(tester, AppColors.christmas, snowOnOpen: true);
      expect(find.byType(Snowfall), findsOneWidget);
      expect(find.text('Noël'), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.hasScheduledFrame, isTrue);

      // 3 s de neige, puis le fondu : au plus 4 s en tout
      await tester.pump(
        const Duration(seconds: 1) +
            Snowfall.fadeDelay +
            Snowfall.fadeDuration +
            const Duration(milliseconds: 100),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('does not start snowing when the color becomes Christmas', (
      tester,
    ) async {
      await pump(tester, AppColors.blue, snowOnOpen: true);
      await pump(tester, AppColors.christmas, snowOnOpen: true);

      expect(snowflakePattern, findsOneWidget);
      expect(find.byType(Snowfall), findsNothing);
    });

    testWidgets('keeps the app bar content mounted when the color changes', (
      tester,
    ) async {
      await pump(tester, AppColors.blue, snowOnOpen: true);
      final before = tester.element(find.text('Noël'));

      await pump(tester, AppColors.christmas, snowOnOpen: true);
      expect(tester.element(find.text('Noël')), same(before));

      await pump(tester, AppColors.green, snowOnOpen: true);
      expect(tester.element(find.text('Noël')), same(before));
    });

    testWidgets('stops snowing when animations get reduced mid-snow', (
      tester,
    ) async {
      await pump(tester, AppColors.christmas, snowOnOpen: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(snowPaint, findsOneWidget);

      await pump(
        tester,
        AppColors.christmas,
        snowOnOpen: true,
        reduceMotion: true,
      );
      await pump(tester, AppColors.christmas, snowOnOpen: true);

      expect(snowPaint, findsNothing);
    });

    testWidgets('does not snow when animations are reduced', (tester) async {
      await pump(
        tester,
        AppColors.christmas,
        snowOnOpen: true,
        reduceMotion: true,
      );

      expect(
        find.descendant(
          of: find.byType(Snowfall),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });
  });
}
