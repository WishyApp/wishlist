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

/// Normalised code and name of every currency, sorted by name, built once
/// per language: a keystroke in the picker only filters this list.
class _SearchEntry {
  _SearchEntry(this.code, this.name)
      : normalizedCode = normalizeString(code),
        normalizedName = normalizeString(name);

  final String code;
  final String name;
  final String normalizedCode;
  final String normalizedName;
}

final Map<String, List<_SearchEntry>> _searchIndexes = {};

List<_SearchEntry> _searchIndex(String languageCode) {
  final key = languageCode == 'fr' ? 'fr' : 'en';
  return _searchIndexes.putIfAbsent(
    key,
    () => [
      for (final code in supportedCurrencyCodes)
        _SearchEntry(code, currencyName(code, key)),
    ]..sort((a, b) => a.normalizedName.compareTo(b.normalizedName)),
  );
}

/// Devises dont le code ou le nom (sans accents ni casse) contient [query].
/// Un code égal à la requête passe en premier, le reste est trié par nom.
List<String> searchCurrencies(String query, String languageCode) {
  final q = normalizeString(query.trim());
  final matches = [
    for (final entry in _searchIndex(languageCode))
      if (q.isEmpty ||
          entry.normalizedCode.contains(q) ||
          entry.normalizedName.contains(q))
        entry.code,
  ];
  if (q.isNotEmpty) {
    final exact = matches.indexWhere((c) => normalizeString(c) == q);
    if (exact > 0) {
      matches.insert(0, matches.removeAt(exact));
    }
  }
  return matches;
}
