import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish/wish_sort_type.dart';
import 'package:wishlist/shared/utils/wish_sort_utils.dart';

Wish _wish(int id, {double? price, String currency = 'EUR'}) => Wish(
      id: id,
      createdAt: DateTime(2026),
      name: 'wish $id',
      description: '',
      price: price,
      currency: currency,
      quantity: 1,
      wishlistId: 1,
      updatedBy: 'u',
      updatedAt: DateTime(2026),
    );

void main() {
  const rates = ExchangeRates({'USD': 1, 'EUR': 0.5, 'JPY': 100});
  final a = _wish(1, price: 50, currency: 'JPY'); // 0.25 EUR
  final b = _wish(2, price: 10); // 10 EUR
  final c = _wish(3, price: 10, currency: 'CHF'); // no rate
  final d = _wish(4);
  final wishs = IList([d, c, b, a]);

  double? toEur(Wish w) => w.price == null
      ? null
      : rates.convert(w.price!, from: w.currency, to: 'EUR');

  group('sortAndFilterWishs price', () {
    test('ascending uses the converted price, unconvertible last', () {
      final result = WishSortUtils.sortAndFilterWishs(
        wishs,
        wishSort: const WishSort(
          type: WishSortType.price,
          order: SortOrder.ascending,
        ),
        comparablePrice: toEur,
      );
      expect(result.take(2).toList(), [a, b]);
      expect(result.skip(2).toSet(), {c, d});
    });

    test('descending puts the highest converted price first', () {
      final result = WishSortUtils.sortAndFilterWishs(
        wishs,
        wishSort: const WishSort(
          type: WishSortType.price,
          order: SortOrder.descending,
        ),
        comparablePrice: toEur,
      );
      expect(result.take(2).toList(), [b, a]);
      expect(result.skip(2).toSet(), {c, d});
    });

    test('defaults to the raw price', () {
      final result = WishSortUtils.sortAndFilterWishs(
        wishs,
        wishSort: const WishSort(
          type: WishSortType.price,
          order: SortOrder.ascending,
        ),
      );
      expect(result.first.price, 10);
      expect(result.last, d);
    });
  });
}
