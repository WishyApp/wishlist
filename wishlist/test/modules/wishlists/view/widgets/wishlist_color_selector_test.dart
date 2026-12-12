import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_color_selector.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/widgets/snowflake_pattern_painter.dart';

import '../../../../pump_app.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Color selected = AppColors.blue,
    ValueChanged<Color>? onSelected,
    Locale? locale,
  }) {
    return tester.pumpApp(
      WishlistColorSelector(
        selected: selected,
        onSelected: onSelected ?? (_) {},
      ),
      locale: locale,
    );
  }

  Finder swatch(String label) => find.bySemanticsLabel(label);

  testWidgets('shows the four plain colors and the Christmas swatch', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(InkResponse), findsNWidgets(5));
    expect(swatch('Noël'), findsOneWidget);
  });

  testWidgets('names the Christmas swatch in English', (tester) async {
    await pump(tester, locale: const Locale('en'));

    expect(swatch('Christmas'), findsOneWidget);
  });

  testWidgets('tapping the Christmas swatch selects AppColors.christmas', (
    tester,
  ) async {
    Color? picked;
    await pump(tester, onSelected: (color) => picked = color);

    await tester.tap(swatch('Noël'));

    expect(picked, AppColors.christmas);
  });

  testWidgets('only the Christmas swatch previews the snowflakes', (
    tester,
  ) async {
    await pump(tester);

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is SnowflakePatternPainter,
      ),
      findsOneWidget,
    );
  });

  testWidgets('marks only the selected swatch as selected', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, selected: AppColors.christmas);

    expect(
      tester.getSemantics(swatch('Noël')),
      matchesSemantics(
        label: 'Noël',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
    handle.dispose();
  });

  testWidgets('selecting a swatch does not move its preview', (tester) async {
    final preview = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is SnowflakePatternPainter,
    );
    await pump(tester);
    final before = tester.getRect(preview);

    await pump(tester, selected: AppColors.christmas);

    expect(tester.getRect(preview), before);
  });
}
