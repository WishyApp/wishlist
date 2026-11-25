import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the user lets the app send crash reports to Sentry (on by
/// default, the user can object to it in the settings).
///
/// Off at launch, Sentry is not started at all. Turned off while the app
/// runs, the choice applies at once: [eventFilter] and [transactionFilter]
/// drop what is still on its way, then Sentry, native SDKs included, is
/// closed. Turned back on, reports resume at the next launch.
class CrashReportsConsent {
  @visibleForTesting
  CrashReportsConsent({
    required bool enabled,
    SharedPreferences? prefs,
    Future<void> Function()? closeSentry,
  })  : _enabled = enabled,
        _sentryRunning = enabled,
        _prefs = prefs,
        _closeSentry = closeSentry ?? Sentry.close;

  /// Reads the saved choice; to await before starting Sentry.
  static Future<CrashReportsConsent> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return CrashReportsConsent(
        enabled: prefs.getBool(_key) ?? true,
        prefs: prefs,
      );
    } on Object catch (e) {
      // Unreadable preferences: nothing tells the user objected
      debugPrint('[Wishy crash reports] could not read the choice: $e');
      return CrashReportsConsent(enabled: true);
    }
  }

  static const _key = 'crash_reports_enabled';

  bool _enabled;

  /// Started at launch and not closed since. Sentry is only started at
  /// launch: once off, reports wait for the next launch.
  bool _sentryRunning;
  final SharedPreferences? _prefs;
  final Future<void> Function() _closeSentry;

  bool get isEnabled => _enabled;

  /// On, but Sentry is not running (off at launch, or turned off then back on
  /// during this session): nothing is sent before the next launch.
  bool get resumesAtNextLaunch => _enabled && !_sentryRunning;

  /// Effective at once in memory, then saved for the next launches.
  Future<void> setEnabled({required bool enabled}) async {
    if (enabled == _enabled) {
      return;
    }
    _enabled = enabled;
    try {
      await _prefs?.setBool(_key, enabled);
    } on Object catch (e) {
      debugPrint('[Wishy crash reports] could not save the choice: $e');
    }
    if (!enabled) {
      _sentryRunning = false;
      try {
        await _closeSentry();
      } on Object catch (e) {
        // The filters still drop everything
        debugPrint('[Wishy crash reports] could not close Sentry: $e');
      }
    }
  }

  /// `beforeSend`: drops every event once reports are off, otherwise hands
  /// it to [next].
  BeforeSendCallback eventFilter(BeforeSendCallback next) =>
      (event, hint) => _enabled ? next(event, hint) : null;

  /// `beforeSendTransaction`, see [eventFilter].
  BeforeSendTransactionCallback get transactionFilter =>
      (transaction, hint) => _enabled ? transaction : null;
}

/// Loaded in `main` before Sentry starts, then given to the app.
final crashReportsConsentProvider = Provider<CrashReportsConsent>(
  (ref) => throw UnimplementedError('Overridden in main'),
);

/// The switch of the settings.
final crashReportsEnabledProvider =
    NotifierProvider<CrashReportsEnabledNotifier, bool>(
  CrashReportsEnabledNotifier.new,
);

class CrashReportsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(crashReportsConsentProvider).isEnabled;

  Future<void> set({required bool enabled}) async {
    // The consent changes in memory before its first await: the screen that
    // rebuilds on the new state reads it up to date.
    final saved =
        ref.read(crashReportsConsentProvider).setEnabled(enabled: enabled);
    state = enabled;
    await saved;
  }
}

/// Reports are on but wait for the next launch, see
/// [CrashReportsConsent.resumesAtNextLaunch].
final crashReportsResumeAtNextLaunchProvider = Provider<bool>((ref) {
  ref.watch(crashReportsEnabledProvider);
  return ref.read(crashReportsConsentProvider).resumesAtNextLaunch;
});
