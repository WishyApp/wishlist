import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';
import 'package:wishlist/shared/infra/app_language.dart';

void main() {
  test('names every language the app is translated into', () {
    // A new .arb without a name here would never show in the picker
    final translated =
        AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();

    expect(appLanguageCodes.toSet(), translated);
    expect(appLanguageCodes, ['fr', 'en', 'hy']);
  });

  group('AppLanguageStore', () {
    test('follows the phone when nothing was picked', () async {
      expect(await AppLanguageStore.load(), isNull);
    });

    test('reads back the saved language', () async {
      await AppLanguageStore.save('hy');

      expect(await AppLanguageStore.load(), 'hy');
    });

    test('forgets the choice when going back to the phone language', () async {
      await AppLanguageStore.save('en');
      await AppLanguageStore.save(null);

      expect(await AppLanguageStore.load(), isNull);
    });

    test('ignores a language the app no longer has', () async {
      SharedPreferences.setMockInitialValues({'app_language': 'de'});

      expect(await AppLanguageStore.load(), isNull);
    });
  });

  group('appLanguageProvider', () {
    test('starts from the language read at launch', () {
      final container = ProviderContainer(
        overrides: [initialAppLanguageProvider.overrideWithValue('en')],
      );
      addTearDown(container.dispose);

      expect(container.read(appLanguageProvider), 'en');
      expect(container.read(appLocaleProvider), const Locale('en'));
    });

    test('gives no locale to follow the phone', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(appLanguageProvider), isNull);
      expect(container.read(appLocaleProvider), isNull);
    });

    test('applies a pick at once and saves it', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(appLanguageProvider.notifier).set('hy');

      expect(container.read(appLocaleProvider), const Locale('hy'));
      expect(await AppLanguageStore.load(), 'hy');
    });
  });
}
