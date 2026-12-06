/// Exchange rates expressed in units of each currency per 1 USD.
class ExchangeRates {
  const ExchangeRates(this.perUsd);

  static const empty = ExchangeRates({});

  final Map<String, double> perUsd;

  /// [amount] converted from [from] to [to], null if a rate is missing.
  /// The same currency needs no rate.
  double? convert(double amount, {required String from, required String to}) {
    if (from == to) {
      return amount;
    }
    final fromRate = perUsd[from];
    final toRate = perUsd[to];
    if (fromRate == null || toRate == null || fromRate == 0) {
      return null;
    }
    return amount * toRate / fromRate;
  }
}

/// Oldest `exchange_rates.updated_at` the app still converts with. The table
/// is refreshed daily by an Edge Function, so a week means several runs in a
/// row failed: past that, totals would silently age, and showing one total per
/// currency is more honest than a stale conversion.
const maxExchangeRateAge = Duration(days: 7);

/// Rates of the `exchange_rates` [rows] (`currency`, `rate`, `updated_at`)
/// that are at most [maxAge] old at [now]. A row with a missing or unreadable
/// date counts as too old. [now] is the phone's clock: a clock set far ahead
/// makes every rate look too old (totals fall back to one per currency), one
/// set far behind lets old rates through.
Map<String, double> freshExchangeRates(
  Iterable<Map<String, dynamic>> rows, {
  required DateTime now,
  Duration maxAge = maxExchangeRateAge,
}) {
  final rates = <String, double>{};
  for (final row in rows) {
    final updatedAt = DateTime.tryParse('${row['updated_at']}');
    if (updatedAt == null || now.difference(updatedAt) > maxAge) {
      continue;
    }
    rates[row['currency'] as String] = (row['rate'] as num).toDouble();
  }
  return rates;
}
