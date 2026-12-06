import 'package:intl/intl.dart';
import 'package:wishlist/shared/currency/price_total.dart';

/// Helpers utilitaires pour formater les valeurs dans l'application.
class Formatters {
  static const _nbsp = ' ';

  /// Symbol of the viewer's own currency, ISO code for any other one.
  static String currencyLabel(
    String currencyCode, {
    required String viewerCurrencyCode,
    required String locale,
  }) {
    if (currencyCode == viewerCurrencyCode) {
      return NumberFormat.simpleCurrency(locale: locale, name: currencyCode)
          .currencySymbol;
    }
    return currencyCode;
  }

  /// Formats [amount] in [currencyCode], with the digits of that currency.
  /// A foreign currency shows its code, the viewer's one its symbol.
  static String currency(
    num amount, {
    required String currencyCode,
    required String viewerCurrencyCode,
    required String locale,
  }) {
    final symbol = currencyLabel(
      currencyCode,
      viewerCurrencyCode: viewerCurrencyCode,
      locale: locale,
    );
    final formatted = NumberFormat.currency(
      locale: locale,
      name: currencyCode,
      symbol: symbol,
    ).format(amount);

    // "USD30.00": a code glued to the digits is unreadable.
    if (symbol == currencyCode && formatted.startsWith(symbol)) {
      final rest = formatted.substring(symbol.length);
      if (rest.isNotEmpty && !_isSpace(rest[0])) {
        return '$symbol$_nbsp$rest';
      }
    }
    return formatted;
  }

  static bool _isSpace(String char) =>
      char == ' ' || char == _nbsp || char == ' ';

  /// A total: in the viewer's currency (with "≈" when it is approximate), or
  /// one amount per currency, sorted by code, when nothing could be converted.
  static String priceTotal(PriceTotal total, {required String locale}) {
    switch (total) {
      case ConvertedTotal():
        final formatted = currency(
          total.amount,
          currencyCode: total.currency,
          viewerCurrencyCode: total.currency,
          locale: locale,
        );
        return total.isApproximate ? '≈ $formatted' : formatted;
      case PerCurrencyTotals():
        final codes = total.totals.keys.toList()..sort();
        return codes
            .map(
              (code) => currency(
                total.totals[code]!,
                currencyCode: code,
                viewerCurrencyCode: '',
                locale: locale,
              ),
            )
            .join(' · ');
    }
  }
}
