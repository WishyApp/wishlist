import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/currency/price_total.dart';

void main() {
  const rates = ExchangeRates({'USD': 1, 'EUR': 0.5});

  PriceTotal? total(
    List<({double amount, String currency})> prices, {
    ExchangeRates r = rates,
  }) =>
      computePriceTotal(prices, target: 'EUR', rates: r);

  void expectConverted(
    PriceTotal? t,
    double amount, {
    required bool approximate,
  }) {
    expect(t, isA<ConvertedTotal>());
    final c = t! as ConvertedTotal;
    expect(c.amount, amount);
    expect(c.currency, 'EUR');
    expect(c.isApproximate, approximate);
  }

  test('same currency is exact', () {
    expectConverted(
      total([(amount: 10, currency: 'EUR'), (amount: 5, currency: 'EUR')]),
      15,
      approximate: false,
    );
  });

  test('converted amount is approximate', () {
    expectConverted(
      total([(amount: 10, currency: 'EUR'), (amount: 10, currency: 'USD')]),
      15,
      approximate: true,
    );
  });

  test('amount without rate is skipped and flagged', () {
    expectConverted(
      total([(amount: 10, currency: 'EUR'), (amount: 10, currency: 'JPY')]),
      10,
      approximate: true,
    );
  });

  test('nothing convertible gives per currency totals', () {
    final t = total(
      [
        (amount: 10, currency: 'USD'),
        (amount: 5, currency: 'JPY'),
        (amount: 2, currency: 'USD'),
      ],
      r: ExchangeRates.empty,
    );
    expect(t, isA<PerCurrencyTotals>());
    expect(
      (t! as PerCurrencyTotals).totals,
      const IMapConst<String, double>({'USD': 12, 'JPY': 5}),
    );
  });

  test('non positive or no amounts give null', () {
    expect(total([(amount: 0, currency: 'EUR')]), isNull);
    expect(total([]), isNull);
  });
}
