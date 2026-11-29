abstract class CurrencyRepository {
  /// Currency saved on the profile of [userId], null if none yet.
  Future<String?> getUserCurrency(String userId);

  /// Saves [code] on the profile of [userId]: the id that was read, not
  /// whoever is signed in when the write lands.
  Future<void> setUserCurrency(String userId, String code);

  /// Units of each currency per 1 USD.
  Future<Map<String, double>> getExchangeRates();
}
