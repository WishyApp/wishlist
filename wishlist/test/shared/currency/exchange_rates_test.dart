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
}
