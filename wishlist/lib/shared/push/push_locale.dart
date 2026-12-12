import 'package:flutter/widgets.dart';
import 'package:wishlist/shared/infra/app_language.dart';

/// The language of the push texts: the one picked in the settings when set,
/// else the phone's, like the app UI.
///
/// [picked] is resolved against the supported list too, as `MaterialApp`
/// does: a stored code the app cannot display (or the server would reject)
/// falls back like the UI instead of reaching `register_device_token`.
String pushLocaleFor(String? picked, List<Locale> systemLocales) =>
    resolvePushLocale(picked == null ? systemLocales : [Locale(picked)]);

/// The language the app UI uses for [systemLocales], and so the one the
/// notification texts must use.
///
/// Same rule and same list as `MaterialApp`, which follows the system with no
/// override: an unsupported system language falls back to French.
String resolvePushLocale(List<Locale> systemLocales) {
  return basicLocaleListResolution(
    systemLocales,
    appSupportedLocales,
  ).languageCode;
}
