import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/push/push_locale.dart';

void main() {
  test('a French system gives fr', () {
    expect(resolvePushLocale([const Locale('fr', 'FR')]), 'fr');
  });

  test('an Armenian system gives hy', () {
    expect(resolvePushLocale([const Locale('hy', 'AM')]), 'hy');
  });

  test('an English system gives en', () {
    expect(resolvePushLocale([const Locale('en', 'GB')]), 'en');
  });

  test('an unsupported language falls back to French, like the app', () {
    expect(resolvePushLocale([const Locale('de', 'DE')]), 'fr');
  });

  test('the first supported language of the list wins', () {
    expect(
      resolvePushLocale([const Locale('de', 'DE'), const Locale('en', 'US')]),
      'en',
    );
  });
}
