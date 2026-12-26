import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/booked_wishes/view/widgets/booked_wishes_stats.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../pump_app.dart';

void main() {
  BookedWishWithDetails booked(int id, double price, String currency) =>
      fakeBookedWish1.copyWith(
        wish: Wish(
          id: id,
          createdAt: fakeCreatedAt,
          name: 'Wish $id',
          description: '',
          price: price,
          currency: currency,
          quantity: 1,
          wishlistId: 1,
          updatedBy: fakeCurrentUserId,
          updatedAt: fakeUpdatedAt,
        ),
      );

  BookedWishWithDetails bookedTimes(
    int id,
    double price,
    String currency,
    int quantity,
  ) =>
      booked(id, price, currency).copyWith(bookedQuantity: quantity);

  Future<void> pumpStats(
    WidgetTester tester,
    List<BookedWishWithDetails> wishes, {
    Future<ExchangeRates> Function()? rates,
  }) async {
    await tester.pumpApp(
      BookedWishesStats(bookedWishes: wishes, countLabel: '2 cadeaux'),
      overrides: [
        viewerCurrencyProvider.overrideWithValue('EUR'),
        exchangeRatesProvider.overrideWith(
          (ref) =>
              rates?.call() ??
              Future.value(const ExchangeRates({'USD': 1, 'EUR': 0.5})),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  /// Rates that never load.
  Future<ExchangeRates> loading() => Completer<ExchangeRates>().future;

  Future<ExchangeRates> empty() async => ExchangeRates.empty;

  String text(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => (t.textSpan?.toPlainText() ?? t.data) ?? '')
      .join();

  testWidgets('a converted total is approximate', (tester) async {
    await pumpStats(tester, [booked(1, 10, 'EUR'), booked(2, 10, 'USD')]);

    expect(text(tester), contains('≈ 15,00 €'));
  });

  testWidgets('a total in the viewer currency is exact', (tester) async {
    await pumpStats(tester, [booked(1, 10, 'EUR'), booked(2, 5, 'EUR')]);

    expect(text(tester), contains('15,00 €'));
    expect(text(tester), isNot(contains('≈')));
  });

  testWidgets('without rates, own prices are summed and marked approximate',
      (tester) async {
    await pumpStats(
      tester,
      [booked(1, 10, 'EUR'), booked(2, 5, 'EUR'), booked(3, 10, 'USD')],
      rates: empty,
    );

    expect(text(tester), contains('≈ 15,00 €'));
    expect(text(tester), isNot(contains('USD')));
  });

  testWidgets(
      'without rates and nothing in the viewer currency, totals per '
      'currency', (tester) async {
    await pumpStats(
      tester,
      [booked(1, 10, 'USD'), booked(2, 5, 'USD'), booked(3, 45, 'GBP')],
      rates: empty,
    );

    final shown = text(tester);
    expect(shown, contains('GBP · '));
    expect(shown, contains('45,00'));
    expect(shown, contains('15,00'));
    expect(shown, contains('USD'));
    expect(shown, isNot(contains('≈')));
    expect(shown, isNot(contains('€')));
  });

  testWidgets('while rates load, a total needing a conversion is hidden',
      (tester) async {
    await pumpStats(
      tester,
      [booked(1, 10, 'EUR'), booked(2, 10, 'USD')],
      rates: loading,
    );

    expect(text(tester), contains('2 cadeaux'));
    expect(text(tester), isNot(contains('•')));
    expect(text(tester), isNot(contains('€')));
  });

  testWidgets('while rates load, a total in the viewer currency is shown',
      (tester) async {
    await pumpStats(
      tester,
      [booked(1, 10, 'EUR'), booked(2, 5, 'EUR')],
      rates: loading,
    );

    expect(text(tester), contains('15,00 €'));
    expect(text(tester), isNot(contains('≈')));
  });

  testWidgets('every booked copy counts in the total', (tester) async {
    await pumpStats(tester, [
      bookedTimes(1, 20, 'EUR', 3),
      bookedTimes(2, 10, 'EUR', 1),
    ]);

    expect(text(tester), contains('70,00\u00a0€'));
  });

  testWidgets('every booked copy counts in a converted total', (tester) async {
    await pumpStats(tester, [bookedTimes(1, 10, 'USD', 2)]);

    expect(text(tester), contains('≈ 10,00\u00a0€'));
  });

  testWidgets('a pledge counts for its amount, not the price', (
    tester,
  ) async {
    await pumpStats(tester, [
      booked(1, 10, 'EUR'),
      booked(2, 1250, 'EUR').copyWith(contributionAmount: 40),
    ]);

    expect(text(tester), contains('50,00\u00a0€'));
  });
}
