import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/currency/currency_data.dart';

void main() {
  group('defaultCurrencyForCountry', () {
    test('maps known countries', () {
      expect(defaultCurrencyForCountry('FR'), 'EUR');
      expect(defaultCurrencyForCountry('US'), 'USD');
      expect(defaultCurrencyForCountry('CH'), 'CHF');
      expect(defaultCurrencyForCountry('MA'), 'MAD');
      expect(defaultCurrencyForCountry('SN'), 'XOF');
      expect(defaultCurrencyForCountry('AE'), 'AED');
    });

    test('picks the currency of everyday prices when several are current', () {
      expect(defaultCurrencyForCountry('PA'), 'USD');
      expect(defaultCurrencyForCountry('ZW'), 'USD');
      expect(defaultCurrencyForCountry('KH'), 'USD');
      expect(defaultCurrencyForCountry('NA'), 'NAD');
      expect(defaultCurrencyForCountry('BT'), 'BTN');
      expect(defaultCurrencyForCountry('LS'), 'LSL');
      expect(defaultCurrencyForCountry('HT'), 'HTG');
      expect(defaultCurrencyForCountry('SV'), 'USD');
    });

    test('is case insensitive', () {
      expect(defaultCurrencyForCountry('ca'), 'CAD');
    });

    test('falls back to EUR when null or unknown', () {
      expect(defaultCurrencyForCountry(null), 'EUR');
      expect(defaultCurrencyForCountry('ZZ'), 'EUR');
    });
  });

  group('currencyName', () {
    test('returns French and English names', () {
      expect(currencyName('USD', 'fr'), 'Dollar des États-Unis');
      expect(currencyName('USD', 'en'), 'US Dollar');
    });

    test('uses English for other languages and raw code when unknown', () {
      expect(currencyName('USD', 'de'), 'US Dollar');
      expect(currencyName('QQQ', 'fr'), 'QQQ');
    });
  });

  group('searchCurrencies', () {
    test('matches names ignoring accents and case', () {
      expect(searchCurrencies('etats', 'fr'), contains('USD'));
    });

    test('puts an exact code first', () {
      expect(searchCurrencies('cad', 'en').first, 'CAD');
    });

    test('empty query returns everything', () {
      expect(
        searchCurrencies('', 'fr').length,
        supportedCurrencyCodes.length,
      );
    });
  });

  test('isSupportedCurrency', () {
    expect(isSupportedCurrency('EUR'), isTrue);
    expect(isSupportedCurrency('XXX'), isFalse);
  });

  test('generated data sanity', () {
    expect(supportedCurrencyCodes.length, inInclusiveRange(150, 170));
    expect(
      currencyByCountry.values.every(supportedCurrencyCodes.contains),
      isTrue,
    );
    for (final c in ['EUR', 'MAD', 'XOF', 'AED']) {
      expect(supportedCurrencyCodes, contains(c));
    }
  });
}
