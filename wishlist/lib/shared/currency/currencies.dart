import 'package:intl/intl.dart';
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

/// Number of decimals of [code] according to intl (JPY 0, EUR 2, KWD 3...),
/// 2 for an unknown code.
int currencyDecimalDigits(String code) =>
    NumberFormat.currency(name: code).decimalDigits ?? 2;

/// Rounds a price typed as text (`.` or `,` separator) half up to [digits]
/// decimals, on the digits themselves so `1,005` gives `1,01` and not a float
/// artefact. The separator the user typed is kept; a text with no more than
/// [digits] decimals is returned as is.
String roundPriceText(String text, int digits) {
  final match = RegExp(r'^(\d*)([.,])(\d*)$').firstMatch(text);
  if (match == null) {
    return text;
  }
  final separator = match.group(2)!;
  final fraction = match.group(3)!;
  final intPart = match.group(1)!;
  if (digits == 0 && fraction.isEmpty) {
    return intPart;
  }
  if (fraction.length <= digits) {
    return text;
  }
  final kept = '$intPart${fraction.substring(0, digits)}';
  var rounded = kept.isEmpty ? '0' : kept;
  if (fraction.codeUnitAt(digits) >= 0x35) {
    rounded = (BigInt.parse(rounded) + BigInt.one)
        .toString()
        .padLeft(kept.length, '0');
  }
  if (digits == 0) {
    return rounded;
  }
  final split = rounded.length - digits;
  return '${split == 0 ? '0' : rounded.substring(0, split)}$separator'
      '${rounded.substring(split)}';
}
