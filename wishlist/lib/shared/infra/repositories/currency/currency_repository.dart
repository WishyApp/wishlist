import 'package:wishlist/shared/currency/exchange_rates.dart';

abstract class CurrencyRepository {
  /// Currency saved on the profile of [userId], null if none yet.
  Future<String?> getUserCurrency(String userId);

  /// Saves [code] on the profile of [userId]: the id that was read, not
  /// whoever is signed in when the write lands.
  Future<void> setUserCurrency(String userId, String code);

  /// Units of each currency per 1 USD, without the rates too old to be used
  /// (see [maxExchangeRateAge]).
  Future<Map<String, double>> getExchangeRates();
}
