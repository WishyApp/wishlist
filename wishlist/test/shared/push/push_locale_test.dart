import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';
import 'package:wishlist/shared/push/push_locale.dart';

void main() {
  test('a French system gives fr', () {
    expect(resolvePushLocale([const Locale('fr', 'FR')]), 'fr');
  });

  test('an Armenian system gives hy', () {
    expect(resolvePushLocale([const Locale('hy', 'AM')]), 'hy');
  });

  test('an unsupported language resolves like MaterialApp', () {
    const german = [Locale('de', 'DE')];
    expect(
      resolvePushLocale(german),
      basicLocaleListResolution(german, AppLocalizations.supportedLocales)
          .languageCode,
    );
  });

  test('the first supported language of the list wins', () {
    expect(
      resolvePushLocale([const Locale('de', 'DE'), const Locale('en', 'US')]),
      'en',
    );
  });
}
