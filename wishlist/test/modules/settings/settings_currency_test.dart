import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/modules/settings/view/settings_screen.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository.dart';
import 'package:wishlist/shared/infra/repositories/currency/currency_repository_provider.dart';
import 'package:wishlist/shared/widgets/settings_line.dart';

import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

class _UserIdNotifier extends CurrentUserIdNotifier {
  @override
  String? build() => 'user-1';
}

class _FakeCurrencyRepository implements CurrencyRepository {
  _FakeCurrencyRepository({this.failOnSet = false});

  String stored = 'EUR';
  final bool failOnSet;
  final List<String> setCalls = [];
  final List<String> setUserIds = [];
  int getCalls = 0;

  @override
  Future<String?> getUserCurrency(String userId) async {
    getCalls++;
    return stored;
  }

  @override
  Future<void> setUserCurrency(String userId, String code) async {
    setCalls.add(code);
    setUserIds.add(userId);
    if (failOnSet) {
      throw Exception('write failed');
    }
    stored = code;
  }

  @override
  Future<Map<String, double>> getExchangeRates() async => {};
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpSettings(
    WidgetTester tester,
    _FakeCurrencyRepository repo,
  ) async {
    await tester.pumpApp(
      const SettingsScreen(),
      overrides: [
        ...settingsScreenOverrides(),
        currencyRepositoryProvider.overrideWithValue(repo),
        currentUserIdProvider.overrideWith(_UserIdNotifier.new),
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder currencyLine() => find.ancestor(
        of: find.text('Devise'),
        matching: find.byType(SettingsLine),
      );

  testWidgets('shows the current currency and changes it', (tester) async {
    final repo = _FakeCurrencyRepository();
    await pumpSettings(tester, repo);

    expect(
      find.descendant(
        of: currencyLine(),
        matching: find.text('Euro (EUR)'),
      ),
      findsOneWidget,
    );

    await tester.tap(currencyLine());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'canadien');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('currency-CAD')));
    await tester.pumpAndSettle();

    expect(repo.setCalls, ['CAD']);
    expect(repo.setUserIds, ['user-1']);
    // Read again once after the change, not on every rebuild.
    expect(repo.getCalls, 2);
    expect(find.text('Dollar canadien (CAD)'), findsOneWidget);
  });

  testWidgets('keeps the currency and shows an error when saving fails',
      (tester) async {
    final repo = _FakeCurrencyRepository(failOnSet: true);
    await pumpSettings(tester, repo);

    await tester.tap(currencyLine());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'canadien');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('currency-CAD')));
    await tester.pumpAndSettle();

    expect(repo.setCalls, ['CAD']);
    expect(find.text('Euro (EUR)'), findsOneWidget);
    expect(find.text('Dollar canadien (CAD)'), findsNothing);
  });
}
