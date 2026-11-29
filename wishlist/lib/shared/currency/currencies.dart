import 'package:wishlist/shared/currency/currency_data.dart';
import 'package:wishlist/shared/utils/string_utils.dart';

const String fallbackCurrency = 'EUR';

final Set<String> _supported = supportedCurrencyCodes.toSet();

bool isSupportedCurrency(String code) => _supported.contains(code);

/// Devise courante du pays, [fallbackCurrency] si absent ou inconnu.
String defaultCurrencyForCountry(String? countryCode) {
  if (countryCode == null) {
    return fallbackCurrency;
  }
  return currencyByCountry[countryCode.toUpperCase()] ?? fallbackCurrency;
}

/// Nom affiché de la devise (`fr` → français, sinon anglais), code brut si
/// absent.
String currencyName(String code, String languageCode) {
  final names = languageCode == 'fr' ? currencyNamesFr : currencyNamesEn;
  return names[code] ?? code;
}

/// Devises dont le code ou le nom (sans accents ni casse) contient [query].
/// Un code égal à la requête passe en premier, le reste est trié par nom.
List<String> searchCurrencies(String query, String languageCode) {
  final q = normalizeString(query.trim());
  final matches = supportedCurrencyCodes.where((code) {
    if (q.isEmpty) {
      return true;
    }
    return normalizeString(code).contains(q) ||
        normalizeString(currencyName(code, languageCode)).contains(q);
  }).toList()
    ..sort(
      (a, b) => normalizeString(
        currencyName(a, languageCode),
      ).compareTo(normalizeString(currencyName(b, languageCode))),
    );
  if (q.isNotEmpty) {
    final exact = matches.indexWhere((c) => normalizeString(c) == q);
    if (exact > 0) {
      matches.insert(0, matches.removeAt(exact));
    }
  }
  return matches;
}
