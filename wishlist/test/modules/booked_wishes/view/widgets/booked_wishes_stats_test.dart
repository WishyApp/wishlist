import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  Future<void> pumpStats(
    WidgetTester tester,
    List<BookedWishWithDetails> wishes,
  ) async {
    await tester.pumpApp(
      BookedWishesStats(bookedWishes: wishes, countLabel: '2 cadeaux'),
      overrides: [
        viewerCurrencyProvider.overrideWithValue('EUR'),
        exchangeRatesProvider.overrideWith(
          (ref) async => const ExchangeRates({'USD': 1, 'EUR': 0.5}),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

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
}
