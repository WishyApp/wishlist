import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/l10n/arb/app_localizations.dart';

/// The languages of the app, in the order of the picker, each named in
/// itself so a user lost in a language they cannot read still finds theirs.
const Map<String, String> appLanguageNames = {
  'fr': 'Français',
  'en': 'English',
  'hy': 'Հայերեն',
};

/// The language codes the app is translated into, in picker order.
List<String> get appLanguageCodes => [
      for (final code in appLanguageNames.keys)
        if (AppLocalizations.supportedLocales.any(
          (locale) => locale.languageCode == code,
        ))
          code,
    ];

/// The language the user picked in the settings, kept on this device.
class AppLanguageStore {
  static const _key = 'app_language';

  /// The saved language code, null to follow the phone. To await before the
  /// app starts, so the first frame is already in the right language.
  static Future<String?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_key);
      // A language removed from the app falls back to the phone's
      return appLanguageNames.containsKey(code) ? code : null;
    } on Object catch (e) {
      debugPrint('[Wishy language] could not read the choice: $e');
      return null;
    }
  }

  static Future<void> save(String? code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (code == null) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, code);
      }
    } on Object catch (e) {
      debugPrint('[Wishy language] could not save the choice: $e');
    }
  }
}

/// The language read at launch, overridden in `main`. Null: the phone's.
final initialAppLanguageProvider = Provider<String?>((ref) => null);

/// The language code the app is shown in, null to follow the phone.
final appLanguageProvider = NotifierProvider<AppLanguageNotifier, String?>(
  AppLanguageNotifier.new,
);

class AppLanguageNotifier extends Notifier<String?> {
  @override
  String? build() => ref.watch(initialAppLanguageProvider);

  /// Applied at once, then saved for the next launches.
  Future<void> set(String? code) async {
    if (code == state) {
      return;
    }
    state = code;
    await AppLanguageStore.save(code);
  }
}

/// The locale to give `MaterialApp`, null to follow the phone.
final appLocaleProvider = Provider<Locale?>((ref) {
  final code = ref.watch(appLanguageProvider);
  return code == null ? null : Locale(code);
});

/// The phone's locale. Auto disposed, so it is read again at each use (the
/// phone's language can change while the app runs).
final deviceLocaleProvider = Provider.autoDispose<Locale>(
  (ref) => PlatformDispatcher.instance.locale,
);
