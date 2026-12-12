import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/push/push_locale.dart';
import 'package:wishlist/shared/push/push_permission_status.dart';

/// Keeps the server's copy of this device's FCM token up to date.
///
/// It never asks for the notification permission: it only registers once the
/// user has granted it, and takes the token back from the server when the
/// permission is withdrawn.
class PushTokenService with WidgetsBindingObserver {
  PushTokenService(
    this._messaging,
    this._client, {
    required Future<bool> Function() isGranted,
    required String Function() locale,
    required String platform,
    Duration unregisterTimeout = const Duration(seconds: 5),
    Duration syncTimeout = const Duration(seconds: 20),
  })  : _isGranted = isGranted,
        _locale = locale,
        _platform = platform,
        _unregisterTimeout = unregisterTimeout,
        _syncTimeout = syncTimeout;

  final FirebaseMessaging _messaging;
  final SupabaseClient _client;
  final Future<bool> Function() _isGranted;
  final String Function() _locale;
  final String _platform;
  final Duration _unregisterTimeout;
  final Duration _syncTimeout;

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  bool _started = false;

  /// What the server last accepted from this run: the token and its locale.
  /// Returning to the foreground sends nothing while it is unchanged.
  (String, String)? _lastRegistered;

  /// Whether this install has a token on the server (kept across launches),
  /// so that a withdrawn permission is noticed at the next launch.
  static const registeredKey = 'push_token_registered';

  /// True from the start of [unregister] until the next sign-in. The phone is
  /// about to be signed out: a token minted meanwhile (Android makes a new one
  /// after deleteToken) must not be registered to the leaving account.
  bool _unregistering = false;

  /// Bumped at every sign-in. An unregistration that outlives its timeout
  /// checks it before touching the server or the token: after a sign-in the
  /// token belongs to the next account.
  int _generation = 0;

  /// The [registerIfAllowed] in progress, and whether it was asked again.
  Future<void>? _running;
  bool _again = false;

  /// Set (and kept across launches) when a token may have outlived its
  /// account: an unregistration or a deletion that failed or timed out. The
  /// next sign-in or launch deletes the local token first, whoever is signed
  /// in then and whatever they chose.
  static const cleanupPendingKey = 'push_cleanup_pending';

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    // gotrue also pushes refresh failures into this stream: not ours to
    // handle, and without onError they would reach the zone handler.
    _authSubscription = _client.auth.onAuthStateChange.listen(
      (state) {
        // registerIfAllowed checks the session itself.
        if (state.event == AuthChangeEvent.signedIn) {
          _unregistering = false;
          // Possibly another account: the server must hear about it.
          _lastRegistered = null;
          _generation++;
        }
        if (state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.initialSession) {
          // The previous account's token may still be live under it: drop it
          // before registering for this one.
          unawaited(_cleanUpThenRegister());
        }
        // The session ended without AuthService.signOut (revoked or expired
        // refresh token, password changed elsewhere, global sign-out). No
        // server call is possible without a session: send-push drops the row
        // on the first UNREGISTERED once the local token is gone.
        if (state.event == AuthChangeEvent.signedOut && !_unregistering) {
          unawaited(_deleteLocalToken());
        }
      },
      onError: (Object error) =>
          debugPrint('Ignored auth stream error in the push token: $error'),
    );
    // The FCM token API: the replacement (FID) is no FCM v1 send target.
    // ignore: deprecated_member_use
    _tokenSubscription = _messaging.onTokenRefresh.listen(
      (token) => unawaited(registerIfAllowed()),
      onError: (Object error) =>
          debugPrint('Ignored token refresh error: $error'),
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The permission is changed in the system settings, outside the app.
    if (state == AppLifecycleState.resumed) {
      unawaited(registerIfAllowed());
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    // The server texts follow the language: tell it about the change.
    unawaited(registerIfAllowed());
  }

  /// Brings the server in line with the permission: registers the token when
  /// it is granted, and unregisters it (server and device) when it was
  /// withdrawn since. Called at sign-in, launch, return to the foreground,
  /// token refresh and after our own request.
  Future<void> registerIfAllowed() {
    final running = _running;
    if (running != null) {
      // Another call is in the middle of it (a foreground return and our own
      // request often overlap): never two at once, or both would register,
      // or both would unregister. The state may have changed since that call
      // read it, so it runs once more before it is over.
      _again = true;
      return running;
    }
    return _running = _runSerialised();
  }

  Future<void> _runSerialised() async {
    try {
      do {
        _again = false;
        try {
          // A call that never returns (no timeout on the RPC) must not block
          // every later one.
          await _sync().timeout(_syncTimeout);
        } on TimeoutException catch (e) {
          debugPrint('The push token sync took too long: $e');
        }
      } while (_again);
    } finally {
      _running = null;
    }
  }

  Future<void> _sync() async {
    final generation = _generation;
    try {
      if (_unregistering || _client.auth.currentSession == null) {
        return;
      }
      if (!await _isGranted()) {
        await _unregisterIfWithdrawn();
        return;
      }
      // FCM is off until now: no Google contact before the user opted in.
      await _messaging.setAutoInitEnabled(true);
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token == null) {
        return;
      }
      // A sign-out may have started during the awaits above (its new token
      // would be registered to the leaving account).
      if (_unregistering || _client.auth.currentSession == null) {
        return;
      }
      final locale = _locale();
      if (_lastRegistered == (token, locale)) {
        return;
      }
      await _client.rpc(
        'register_device_token',
        params: {
          'p_token': token,
          'p_platform': _platform,
          'p_locale': locale,
        },
      );
      // Another account signed in, or a sign-out started, while the call was
      // out: what it registered is not this state's to remember.
      if (generation != _generation || _unregistering) {
        return;
      }
      _lastRegistered = (token, locale);
      await _setRegistered(true);
      // The server now has this token under the current account (a token
      // moves from one account to the next): nothing left to clean up.
      await _setCleanupPending(false);
    } catch (e) {
      // Push is a bonus: a failure here (offline) is retried on the next
      // token refresh, sign-in or launch. On iOS the APNs token arrives
      // asynchronously after setAutoInitEnabled(true), so this first getToken
      // often fails: the onTokenRefresh listener completes the registration
      // once the token exists.
      debugPrint('Could not register the push token: $e');
    }
  }

  Future<void> _unregisterIfWithdrawn() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(registeredKey) ?? false)) {
      return;
    }
    // Deleting the token makes Android mint a new one: its refresh comes back
    // here, finds no permission and no flag, and stops.
    try {
      await _unregister(_generation).timeout(_unregisterTimeout);
    } catch (_) {
      // The token may still be live: the next sign-in or launch deletes it.
      await _setCleanupPending(true);
      rethrow;
    }
    await _setRegistered(false);
  }

  Future<bool> _isRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(registeredKey) ?? false;
  }

  Future<void> _setRegistered(bool value) async {
    if (!value) {
      _lastRegistered = null;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(registeredKey, value);
  }

  /// Called before signing out, so the next account on this phone does not
  /// inherit the notifications of this one. Never blocks the sign-out for
  /// more than the timeout, and never throws.
  Future<void> unregister() async {
    _unregistering = true;
    try {
      await _unregister(_generation).timeout(_unregisterTimeout);
      await _setRegistered(false);
    } catch (e) {
      // Timeout, offline, anything: the token may still be live, so the next
      // sign-in or launch deletes it first.
      await _setCleanupPending(true);
      debugPrint('Could not unregister the push token: $e');
    }
  }

  Future<void> _cleanUpThenRegister() async {
    await _cleanUpIfPending();
    await registerIfAllowed();
  }

  /// Deletes the token directly (no getToken, which can fail with FCM off),
  /// and forgets the pending cleanup only once it worked.
  Future<void> _cleanUpIfPending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(cleanupPendingKey) ?? false)) {
        return;
      }
      await _deleteLocalToken(force: true);
    } catch (e) {
      debugPrint('Could not clean up the push token: $e');
    }
  }

  Future<void> _setCleanupPending(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(cleanupPendingKey, value);
    } catch (e) {
      debugPrint('Could not save the push cleanup: $e');
    }
  }

  /// Without [force], only when FCM was turned on: with it off there is no
  /// token, and deleting one would contact Google for nothing.
  Future<void> _deleteLocalToken({bool force = false}) async {
    try {
      if (!force && !_messaging.isAutoInitEnabled) {
        return;
      }
      await _messaging.setAutoInitEnabled(false);
      // ignore: deprecated_member_use
      await _messaging.deleteToken().timeout(_unregisterTimeout);
      await _setRegistered(false);
      await _setCleanupPending(false);
    } catch (e) {
      await _setCleanupPending(true);
      debugPrint('Could not delete the push token: $e');
    }
  }

  /// [generation] is the sign-in count when the sign-out started: once it has
  /// moved on, the timeout has given up on this call and the token may
  /// already be the next account's, so nothing more is done.
  Future<void> _unregister(int generation) async {
    // Before any server call: whatever happens next, the token must be
    // registered again, not skipped, if it comes back.
    _lastRegistered = null;
    // FCM never turned on (no consent yet): there is no token to take back,
    // and asking for one would contact Google.
    // Unless a token is registered: FCM may be off (an offline sign-out, then
    // a restart) with the old one still live.
    if (!_messaging.isAutoInitEnabled && !await _isRegistered()) {
      return;
    }
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null && generation == _generation) {
        try {
          await _client
              .rpc('unregister_device_token', params: {'p_token': token});
        } catch (e) {
          debugPrint('Could not unregister the push token on the server: $e');
        }
      }
    } finally {
      // Whatever failed (getToken included), and even if the server call
      // failed, a new local token makes the old one useless.
      if (generation == _generation) {
        // Off first, so that no token is minted again behind the deletion.
        await _messaging.setAutoInitEnabled(false);
        // ignore: deprecated_member_use
        await _messaging.deleteToken();
      }
    }
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _started = false;
  }
}

/// Whether the device token may be on the server: the permission is granted
/// and, on Android, the signed-in account opted in through our explanation.
Future<bool> isPushPermissionGranted(
  FirebaseMessaging messaging, {
  required bool isIOS,
  required String? userId,
}) async {
  final settings = await messaging.getNotificationSettings();
  final prefs = await SharedPreferences.getInstance();
  final status = pushPermissionStatusOf(
    settings.authorizationStatus,
    isIOS: isIOS,
    asked: prefs.getBool(pushPermissionAskedKeyFor(userId)) ?? false,
  );
  return status == PushPermissionStatus.granted;
}

/// The app's service: the language picked in the settings (else the system
/// one) and the current platform.
PushTokenService createPushTokenService(
  SupabaseClient client, {
  String? Function()? pickedLanguage,
}) {
  return PushTokenService(
    FirebaseMessaging.instance,
    client,
    isGranted: () => isPushPermissionGranted(
      FirebaseMessaging.instance,
      isIOS: Platform.isIOS,
      userId: client.auth.currentUser?.id,
    ),
    locale: () => pushLocaleFor(
      pickedLanguage?.call(),
      PlatformDispatcher.instance.locales,
    ),
    platform: Platform.isIOS ? 'ios' : 'android',
  );
}

/// Tells the server when the language picked in the settings changes, as the
/// push texts follow it. A no-op there when the locale is the same.
ProviderSubscription<String?> listenAppLanguage(
  ProviderContainer container,
  PushTokenService service,
) {
  return container.listen(
    appLanguageProvider,
    (_, __) => unawaited(service.registerIfAllowed()),
  );
}

final pushTokenServiceProvider = Provider<PushTokenService>((ref) {
  final service = createPushTokenService(
    ref.watch(supabaseClientProvider),
    pickedLanguage: () => ref.read(appLanguageProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
