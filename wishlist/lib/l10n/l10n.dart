import 'package:flutter/widgets.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';

export 'package:wishlist/l10n/arb/app_localizations.dart';

/// The languages of the app, for `MaterialApp.supportedLocales` and for the
/// language of the push notifications. The first one is the fallback when
/// no language of the system is supported: keep French first.
const appSupportedLocales = <Locale>[
  Locale('fr'),
  Locale('en'),
  Locale('hy'),
];

extension BuildContextWithLocalizations on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
