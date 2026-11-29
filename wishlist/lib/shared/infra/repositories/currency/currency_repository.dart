abstract class CurrencyRepository {
  /// Currency saved on the current user's profile, null if none yet.
  Future<String?> getCurrentUserCurrency();

  Future<void> setCurrentUserCurrency(String code);

  /// Units of each currency per 1 USD.
  Future<Map<String, double>> getExchangeRates();
}
