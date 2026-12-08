import 'package:flutter/widgets.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';

/// The language the app UI uses for [systemLocales], and so the one the
/// notification texts must use.
///
/// Same rule as `MaterialApp`, which follows the system with no override.
String resolvePushLocale(List<Locale> systemLocales) {
  return basicLocaleListResolution(
    systemLocales,
    AppLocalizations.supportedLocales,
  ).languageCode;
}
