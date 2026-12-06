import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/currency/price_total.dart';
import 'package:wishlist/shared/utils/formatters.dart';

void main() {
  const nbsp = ' ';
  const nnbsp = ' ';

  String format(
    num amount,
    String code,
    String viewer,
    String locale,
  ) =>
      Formatters.currency(
        amount,
        currencyCode: code,
        viewerCurrencyCode: viewer,
        locale: locale,
      );

  group('Formatters.currency', () {
    test('viewer currency uses the symbol', () {
      expect(format(30, 'EUR', 'EUR', 'fr'), '30,00$nbsp€');
    });

    test('foreign currency uses the code', () {
      expect(format(30, 'USD', 'EUR', 'fr'), '30,00${nbsp}USD');
    });

    test('zero-decimal currency, with thousands separator', () {
      expect(format(4500, 'JPY', 'JPY', 'fr'), '4${nnbsp}500$nbsp¥');
    });

    test('english symbol and code placement', () {
      expect(format(30, 'USD', 'USD', 'en'), r'$30.00');
      expect(format(30, 'USD', 'EUR', 'en'), 'USD${nbsp}30.00');
    });

    test('symbol equal to the code', () {
      expect(format(12.5, 'CHF', 'CHF', 'fr'), '12,50${nbsp}CHF');
    });
  });

  test('currencyLabel', () {
    expect(
      Formatters.currencyLabel(
        'EUR',
        viewerCurrencyCode: 'EUR',
        locale: 'fr',
      ),
      '€',
    );
    expect(
      Formatters.currencyLabel(
        'USD',
        viewerCurrencyCode: 'EUR',
        locale: 'fr',
      ),
      'USD',
    );
  });

  group('Formatters.priceTotal', () {
    test('approximate converted total', () {
      expect(
        Formatters.priceTotal(
          const ConvertedTotal(
            amount: 15,
            currency: 'EUR',
            isApproximate: true,
          ),
          locale: 'fr',
        ),
        '≈ 15,00$nbsp€',
      );
    });

    test('exact converted total has no prefix', () {
      expect(
        Formatters.priceTotal(
          const ConvertedTotal(
            amount: 15,
            currency: 'EUR',
            isApproximate: false,
          ),
          locale: 'fr',
        ),
        '15,00$nbsp€',
      );
    });

    test('per-currency totals, sorted by code', () {
      expect(
        Formatters.priceTotal(
          PerCurrencyTotals(const {'USD': 12.0, 'JPY': 5.0}.toIMap()),
          locale: 'fr',
        ),
        '5${nbsp}JPY · 12,00${nbsp}USD',
      );
    });
  });
}
