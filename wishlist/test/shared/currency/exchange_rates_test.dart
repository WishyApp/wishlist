import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';

void main() {
  const rates = ExchangeRates({'USD': 1, 'EUR': 0.5});

  test('converts through USD', () {
    expect(rates.convert(10, from: 'USD', to: 'EUR'), 5);
    expect(rates.convert(10, from: 'EUR', to: 'USD'), 20);
  });

  test('same currency needs no rate', () {
    expect(ExchangeRates.empty.convert(10, from: 'JPY', to: 'JPY'), 10);
  });

  test('missing rate gives null', () {
    expect(ExchangeRates.empty.convert(10, from: 'USD', to: 'EUR'), isNull);
    expect(rates.convert(10, from: 'JPY', to: 'EUR'), isNull);
  });

  group('freshExchangeRates', () {
    final now = DateTime.utc(2026, 12, 2, 12);
    Map<String, dynamic> row(String code, double rate, Object? updatedAt) =>
        {'currency': code, 'rate': rate, 'updated_at': updatedAt};

    test('keeps recent rates', () {
      final fresh = freshExchangeRates(
        [
          row('EUR', 0.5, '2026-12-02T03:00:00+00:00'),
          row('USD', 1, '2026-11-26T12:00:00Z'),
        ],
        now: now,
      );
      expect(fresh, {'EUR': 0.5, 'USD': 1});
    });

    test('drops rates older than the maximum age', () {
      final fresh = freshExchangeRates(
        [
          row('EUR', 0.5, '2026-12-02T03:00:00+00:00'),
          row('GBP', 0.4, '2026-11-25T11:59:00Z'),
        ],
        now: now,
      );
      expect(fresh, {'EUR': 0.5});
    });

    test('drops rates with a missing or unreadable date', () {
      final fresh = freshExchangeRates(
        [row('EUR', 0.5, null), row('USD', 1, 'not a date')],
        now: now,
      );
      expect(fresh, isEmpty);
    });
  });
}
