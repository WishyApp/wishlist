import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Transitive dependency of shared_preferences, to fake a failing store
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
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

  group('resolveAppLanguage', () {
    test('keeps a language the app is translated into', () {
      expect(resolveAppLanguage(const [Locale('en', 'US')]), 'en');
      expect(resolveAppLanguage(const [Locale('hy', 'AM')]), 'hy');
    });

    test('falls back to French', () {
      expect(resolveAppLanguage(const [Locale('de', 'DE')]), 'fr');
      expect(resolveAppLanguage(const []), 'fr');
    });

    test('takes the first translated language of the phone, like the app', () {
      expect(
        resolveAppLanguage(const [Locale('de', 'DE'), Locale('en', 'US')]),
        'en',
      );
    });
  });

  group('deviceLocalesProvider', () {
    testWidgets('is read again when the phone language changes', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      // Kept alive by a listener, as the preview provider does
      container.listen(deviceLocalesProvider, (_, __) {});
      expect(container.read(deviceLocalesProvider), const [Locale('fr', 'FR')]);

      tester.platformDispatcher.localesTestValue = const [
        Locale('de', 'DE'),
        Locale('en', 'GB'),
      ];
      await tester.pump();

      expect(
        container.read(deviceLocalesProvider),
        const [Locale('de', 'DE'), Locale('en', 'GB')],
      );

      // Riverpod's rebuild timer must be over before the test ends
      container.dispose();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('failing store', () {
    test('saves again when the same language is picked after a failure',
        () async {
      final store = _FlakyStore();
      SharedPreferencesStorePlatform.instance = store;
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(appLanguageProvider.notifier).set('en');
      expect(container.read(appLanguageProvider), 'en');
      expect(store.writes, 1);
      expect(await store.getAll(), isEmpty);

      store.failing = false;
      await container.read(appLanguageProvider.notifier).set('en');

      expect(store.writes, 2);
      expect(await store.getAll(), {'flutter.app_language': 'en'});
    });
  });
}

class _FlakyStore extends InMemorySharedPreferencesStore {
  _FlakyStore() : super.empty();

  bool failing = true;
  int writes = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    writes++;
    return failing ? false : super.setValue(valueType, key, value);
  }
}
