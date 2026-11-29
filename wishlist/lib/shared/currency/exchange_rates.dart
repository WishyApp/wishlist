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
