import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/recent_currencies_provider.dart';
import 'package:wishlist/shared/widgets/currency_picker_sheet.dart';

import '../../pump_app.dart';

void main() {
  test('a pick made before the saved ones are read does not erase them',
      () async {
    SharedPreferences.setMockInitialValues({
      'recent_currencies': ['USD', 'JPY'],
    });
    final container = ProviderContainer(retry: noRetry);
    addTearDown(container.dispose);

    container.read(recentCurrenciesProvider.notifier).add('CHF');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(container.read(recentCurrenciesProvider), ['CHF', 'USD', 'JPY']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('recent_currencies'), ['CHF', 'USD', 'JPY']);
  });

  Future<void> openSheet(
    WidgetTester tester,
    ValueSetter<String?> onResult, {
    String selected = 'EUR',
  }) async {
    await tester.pumpApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => onResult(
            await showCurrencyPickerSheet(context, selected: selected),
          ),
          child: const Text('open'),
        ),
      ),
    );
    // Lets the recent currencies load before the sheet reads them.
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'recent_currencies': ['USD', 'JPY'],
    });
  });

  testWidgets('puts the default currency then the recent ones first', (
    tester,
  ) async {
    await openSheet(tester, (_) {});

    final rows = find.byType(ListTile);
    String codeAt(int i) =>
        ((tester.widget<ListTile>(rows.at(i)).trailing! as Row).children.first
                as Text)
            .data!;

    expect([codeAt(0), codeAt(1), codeAt(2)], ['EUR', 'USD', 'JPY']);
  });

  testWidgets('filters the list by name and hides the shortcuts', (
    tester,
  ) async {
    await openSheet(tester, (_) {});

    await tester.enterText(find.byType(TextField), 'yen');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('currency-JPY')), findsOneWidget);
    expect(find.byKey(const ValueKey('currency-EUR')), findsNothing);
    expect(find.byKey(const ValueKey('currency-shortcut-USD')), findsNothing);
  });

  testWidgets(
      'keeps the rounded search field on focus, ringed in the '
      "context's primary color", (tester) async {
    const wishlistColor = Color(0xFF2A9D8F);
    await tester.pumpApp(
      Builder(
        builder: (context) => Theme(
          data: Theme.of(context).copyWith(primaryColor: wishlistColor),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showCurrencyPickerSheet(context, selected: 'EUR'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final decoration =
        tester.widget<TextField>(find.byType(TextField)).decoration!;
    final focused = decoration.focusedBorder! as OutlineInputBorder;
    expect(focused.borderRadius, BorderRadius.circular(16));
    expect(focused.borderSide.color, wishlistColor);
    final enabled = decoration.enabledBorder! as OutlineInputBorder;
    expect(enabled.borderRadius, BorderRadius.circular(16));
    expect(enabled.borderSide, BorderSide.none);
  });

  testWidgets('returns the tapped currency and remembers it', (tester) async {
    String? result;
    await openSheet(tester, (code) => result = code);

    await tester.tap(find.byKey(const ValueKey('currency-shortcut-JPY')));
    await tester.pumpAndSettle();

    expect(result, 'JPY');
    final container = ProviderScope.containerOf(
      tester.element(find.text('open')),
    );
    expect(container.read(recentCurrenciesProvider).first, 'JPY');
  });

  testWidgets('returns null when closed without a choice', (tester) async {
    String? result = 'unset';
    await openSheet(tester, (code) => result = code);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });
}
