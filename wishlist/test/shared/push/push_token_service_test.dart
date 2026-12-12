// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/push/push_locale.dart';
import 'package:wishlist/shared/push/push_token_service.dart';

import '../../fixtures/mock_supabase.dart';

class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

/// An rpc call that succeeds, or fails with [_error].
class FakeRpc extends Fake implements PostgrestFilterBuilder<dynamic> {
  FakeRpc({Object? error, Future<void>? hold})
      : _error = error,
        _hold = hold;
  final Object? _error;
  final Future<void>? _hold;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(dynamic value) onValue, {
    Function? onError,
  }) {
    final error = _error;
    final future = error != null
        ? Future<dynamic>.error(error)
        : Future<dynamic>.value(_hold);
    return future.then(onValue, onError: onError);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockFirebaseMessaging messaging;
  late FakeAuthSession session;
  late StreamController<String> tokenRefresh;
  late List<String> calls;
  late List<Map<String, dynamic>> registerParams;
  late PushTokenService service;
  Object? rpcError;
  var granted = true;
  Completer<bool>? gate;
  Completer<void>? rpcHold;
  var autoInit = false;

  void build({String? userId = 'user-a'}) {
    session = FakeAuthSession(userId: userId);
    addTearDown(session.close);
    when(
      () => session.client.rpc(any(), params: any(named: 'params')),
    ).thenAnswer((invocation) {
      final name = invocation.positionalArguments.first as String;
      calls.add(name);
      if (name == 'register_device_token') {
        registerParams.add(
          invocation.namedArguments[#params] as Map<String, dynamic>,
        );
      }
      return FakeRpc(
        error: rpcError,
        hold: name == 'register_device_token' ? rpcHold?.future : null,
      );
    });
    service = PushTokenService(
      messaging,
      session.client,
      isGranted: () => gate?.future ?? Future.value(granted),
      locale: () => 'fr',
      platform: 'ios',
      unregisterTimeout: const Duration(milliseconds: 50),
      syncTimeout: const Duration(milliseconds: 50),
    );
    addTearDown(service.dispose);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    registerParams = [];
    rpcError = null;
    granted = true;
    gate = null;
    rpcHold = null;
    SharedPreferences.setMockInitialValues({});
    messaging = MockFirebaseMessaging();
    tokenRefresh = StreamController<String>.broadcast();
    addTearDown(tokenRefresh.close);
    when(() => messaging.onTokenRefresh).thenAnswer((_) => tokenRefresh.stream);
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    // As after a registration: FCM was turned on.
    autoInit = true;
    when(() => messaging.isAutoInitEnabled).thenAnswer((_) => autoInit);
    when(() => messaging.setAutoInitEnabled(any())).thenAnswer((i) async {
      autoInit = i.positionalArguments.first as bool;
    });
    when(() => messaging.deleteToken()).thenAnswer((_) async {
      calls.add('deleteToken');
    });
  });

  test('registers with platform and locale when authorized and signed in',
      () async {
    build();

    await service.registerIfAllowed();

    expect(registerParams, [
      {'p_token': 'token-1', 'p_platform': 'ios', 'p_locale': 'fr'},
    ]);
  });

  test('does not register when the permission is not granted', () async {
    build();
    granted = false;

    await service.registerIfAllowed();

    expect(calls, isEmpty);
  });

  test('remembers that the token is on the server', () async {
    build();

    await service.registerIfAllowed();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.registeredKey), isTrue);
  });

  group('registration is not repeated', () {
    test('while the token and the locale are unchanged', () async {
      build();

      await service.registerIfAllowed();
      await service.registerIfAllowed();
      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(registerParams, hasLength(1));
    });

    test('when the token changes', () async {
      build();
      await service.registerIfAllowed();
      when(() => messaging.getToken()).thenAnswer((_) async => 'token-2');

      await service.registerIfAllowed();

      expect(registerParams.map((p) => p['p_token']), ['token-1', 'token-2']);
    });

    test('when the locale changes', () async {
      var locale = 'fr';
      session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      when(
        () => session.client.rpc(any(), params: any(named: 'params')),
      ).thenAnswer((invocation) {
        registerParams.add(
          invocation.namedArguments[#params] as Map<String, dynamic>,
        );
        return FakeRpc();
      });
      service = PushTokenService(
        messaging,
        session.client,
        isGranted: () async => true,
        locale: () => locale,
        platform: 'ios',
      );
      addTearDown(service.dispose);

      await service.registerIfAllowed();
      locale = 'en';
      await service.registerIfAllowed();

      expect(registerParams.map((p) => p['p_locale']), ['fr', 'en']);
    });

    test('when the language is picked in the settings, then reset', () async {
      String? picked;
      session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      when(
        () => session.client.rpc(any(), params: any(named: 'params')),
      ).thenAnswer((invocation) {
        registerParams.add(
          invocation.namedArguments[#params] as Map<String, dynamic>,
        );
        return FakeRpc();
      });
      service = PushTokenService(
        messaging,
        session.client,
        isGranted: () async => true,
        locale: () => pushLocaleFor(picked, [const Locale('en', 'GB')]),
        platform: 'ios',
      );
      addTearDown(service.dispose);

      await service.registerIfAllowed();
      picked = 'hy';
      await service.registerIfAllowed();
      // Unchanged: nothing sent.
      await service.registerIfAllowed();
      // Back to "phone language": the system's English again.
      picked = null;
      await service.registerIfAllowed();

      expect(registerParams.map((p) => p['p_locale']), ['en', 'hy', 'en']);
    });

    test('again for an account that signs in', () async {
      build();
      await service.start();
      await pumpEventQueue();
      expect(registerParams, hasLength(1));

      session.signIn('user-b');
      await pumpEventQueue();

      expect(registerParams, hasLength(2));
    });
  });

  test('unregister, then the same token registered again is not skipped',
      () async {
    build();
    await service.registerIfAllowed();
    await service.unregister();
    registerParams.clear();

    // The next sign-in brings the same token back.
    session.signIn('user-a');
    await service.start();
    await pumpEventQueue();

    expect(registerParams.map((p) => p['p_token']), ['token-1']);
  });

  group('withdrawn permission', () {
    Future<void> registerThenWithdraw() async {
      await service.registerIfAllowed();
      calls.clear();
      granted = false;
    }

    test('unregisters the token on the server and on the device', () async {
      build();
      await registerThenWithdraw();

      await service.registerIfAllowed();

      expect(calls, ['unregister_device_token', 'deleteToken']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PushTokenService.registeredKey), isFalse);
    });

    test('does it once, not at every return to the foreground', () async {
      build();
      await registerThenWithdraw();

      await service.registerIfAllowed();
      calls.clear();
      await service.registerIfAllowed();

      expect(calls, isEmpty);
    });

    test('does nothing when there was never a token', () async {
      build();
      granted = false;

      await service.registerIfAllowed();

      expect(calls, isEmpty);
    });

    test('is noticed when the app comes back to the foreground', () async {
      build();
      await service.start();
      await pumpEventQueue();
      await registerThenWithdraw();

      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await pumpEventQueue();

      expect(calls, ['unregister_device_token', 'deleteToken']);
    });

    test('registers again once the permission is back', () async {
      build();
      await registerThenWithdraw();
      await service.registerIfAllowed();
      registerParams.clear();

      granted = true;
      await service.registerIfAllowed();

      expect(registerParams, hasLength(1));
    });

    test('the token minted after the deletion is not registered', () async {
      build();
      await service.start();
      await pumpEventQueue();
      await registerThenWithdraw();
      when(() => messaging.deleteToken()).thenAnswer((_) async {
        calls.add('deleteToken');
        tokenRefresh.add('token-2');
      });
      registerParams.clear();

      await service.registerIfAllowed();
      await pumpEventQueue();

      expect(registerParams, isEmpty);
      expect(calls, ['unregister_device_token', 'deleteToken']);
    });

    test('a failing server call still drops the device token', () async {
      build();
      await registerThenWithdraw();
      rpcError = Exception('offline');

      await service.registerIfAllowed();

      expect(calls, contains('deleteToken'));
    });
  });

  test('does not register without session', () async {
    build(userId: null);

    await service.registerIfAllowed();

    expect(calls, isEmpty);
  });

  test('registers when a session appears', () async {
    build(userId: null);
    await service.start();
    await pumpEventQueue();
    expect(calls, isEmpty);

    session.signIn('user-b');
    await pumpEventQueue();

    expect(registerParams, hasLength(1));
  });

  test('re-registers on token refresh', () async {
    build();
    await service.start();
    await pumpEventQueue();
    registerParams.clear();
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-2');

    tokenRefresh.add('token-2');
    await pumpEventQueue();

    expect(registerParams.map((p) => p['p_token']), ['token-2']);
  });

  test('a register failure does not escape', () async {
    build();
    rpcError = Exception('offline');

    await service.registerIfAllowed();
  });

  test('unregister calls the RPC before deleteToken', () async {
    build();

    await service.unregister();

    expect(calls, ['unregister_device_token', 'deleteToken']);
    verify(
      () => session.client
          .rpc('unregister_device_token', params: {'p_token': 'token-1'}),
    ).called(1);
  });

  test('unregister swallows a network error', () async {
    build();
    rpcError = Exception('offline');

    await service.unregister();

    expect(calls, contains('deleteToken'));
  });

  test('a token minted during unregister is not registered', () async {
    build();
    await service.start();
    await pumpEventQueue();
    registerParams.clear();
    when(() => messaging.deleteToken()).thenAnswer((_) async {
      calls.add('deleteToken');
      // Android mints a new token right after the deletion.
      tokenRefresh.add('token-2');
    });

    await service.unregister();
    await pumpEventQueue();

    expect(registerParams, isEmpty);
  });

  test('registers again after the next sign-in', () async {
    build();
    await service.start();
    await pumpEventQueue();
    await service.unregister();
    registerParams.clear();

    session.signIn('user-b');
    await pumpEventQueue();

    expect(registerParams, hasLength(1));
  });

  test('unregister gives up when the network hangs', () async {
    build();
    when(() => messaging.getToken())
        .thenAnswer((_) => Completer<String>().future);

    await service.unregister();

    expect(calls, isEmpty);
  });

  test('deletes the local token when the session is lost', () async {
    build();
    await service.start();
    await pumpEventQueue();
    calls.clear();

    session.signOut();
    await pumpEventQueue();

    expect(calls, ['deleteToken']);
  });

  test('a lost session whose token cannot be deleted does not escape',
      () async {
    build();
    when(() => messaging.deleteToken()).thenThrow(Exception('no network'));
    await service.start();
    await pumpEventQueue();

    session.signOut();
    await pumpEventQueue();

    // It was tried, and the failure stayed inside the service.
    verify(() => messaging.deleteToken()).called(1);
  });

  test('a sign-out after unregister does not delete the token twice', () async {
    build();
    await service.start();
    await pumpEventQueue();
    await service.unregister();
    calls.clear();

    session.signOut();
    await pumpEventQueue();

    expect(calls, isEmpty);
  });

  group('a sync that never returns', () {
    test('does not block the next one', () async {
      build();
      gate = Completer<bool>();
      await service.registerIfAllowed();
      expect(registerParams, isEmpty);

      gate = null;
      await service.registerIfAllowed();

      expect(registerParams, hasLength(1));
    });
  });

  test('a registration answered after a sign-in is not remembered', () async {
    build();
    rpcHold = Completer<void>();
    await service.start();
    await pumpEventQueue();
    expect(registerParams, hasLength(1));

    // Account B signs in while A's call is still out.
    session.signIn('user-b');
    await pumpEventQueue();
    rpcHold!.complete();
    await pumpEventQueue();

    // B's own registration was not skipped as "already done".
    expect(registerParams, hasLength(2));
  });

  group('one registerIfAllowed at a time', () {
    test('overlapping calls register once', () async {
      build();
      gate = Completer<bool>();

      final first = service.registerIfAllowed();
      final second = service.registerIfAllowed();
      await pumpEventQueue();
      gate!.complete(true);
      await Future.wait([first, second]);

      expect(registerParams, hasLength(1));
    });

    test('overlapping withdrawals unregister once', () async {
      build();
      await service.registerIfAllowed();
      calls.clear();
      granted = false;
      gate = Completer<bool>();

      final first = service.registerIfAllowed();
      final second = service.registerIfAllowed();
      await pumpEventQueue();
      gate!.complete(false);
      await Future.wait([first, second]);

      expect(calls, ['unregister_device_token', 'deleteToken']);
    });

    test('a call made meanwhile still sees the newest state', () async {
      build();
      granted = false;
      gate = Completer<bool>();

      final first = service.registerIfAllowed();
      await pumpEventQueue();
      // The permission arrives while the first call waits on the old answer.
      gate!.complete(false);
      granted = true;
      gate = null;
      final second = service.registerIfAllowed();
      await Future.wait([first, second]);

      expect(registerParams, hasLength(1));
    });
  });

  group('isPushPermissionGranted', () {
    NotificationSettings settings(AuthorizationStatus status) =>
        NotificationSettings(
          alert: AppleNotificationSetting.enabled,
          announcement: AppleNotificationSetting.notSupported,
          authorizationStatus: status,
          badge: AppleNotificationSetting.enabled,
          carPlay: AppleNotificationSetting.notSupported,
          lockScreen: AppleNotificationSetting.enabled,
          notificationCenter: AppleNotificationSetting.enabled,
          showPreviews: AppleShowPreviewSetting.always,
          timeSensitive: AppleNotificationSetting.notSupported,
          criticalAlert: AppleNotificationSetting.notSupported,
          sound: AppleNotificationSetting.enabled,
          providesAppNotificationSettings:
              AppleNotificationSetting.notSupported,
        );

    Future<bool> check(
      AuthorizationStatus status, {
      required bool isIOS,
      String? userId = 'me',
      Map<String, Object> prefs = const {},
    }) {
      SharedPreferences.setMockInitialValues(prefs);
      when(() => messaging.getNotificationSettings())
          .thenAnswer((_) async => settings(status));
      return isPushPermissionGranted(messaging, isIOS: isIOS, userId: userId);
    }

    test('Android: authorized is not enough without our opt-in', () async {
      expect(
        await check(AuthorizationStatus.authorized, isIOS: false),
        isFalse,
      );
    });

    test('Android: authorized and opted in', () async {
      expect(
        await check(
          AuthorizationStatus.authorized,
          isIOS: false,
          prefs: {'push_permission_asked:me': true},
        ),
        isTrue,
      );
    });

    test('Android: the opt-in of another account does not count', () async {
      expect(
        await check(
          AuthorizationStatus.authorized,
          isIOS: false,
          prefs: {'push_permission_asked:other': true},
        ),
        isFalse,
      );
    });

    test('iOS: authorized needs the opt-in of this account too', () async {
      const accepted = {'push_permission_asked:me': true};
      expect(await check(AuthorizationStatus.authorized, isIOS: true), isFalse);
      expect(
        await check(
          AuthorizationStatus.authorized,
          isIOS: true,
          prefs: accepted,
        ),
        isTrue,
      );
      expect(
        await check(
          AuthorizationStatus.provisional,
          isIOS: true,
          prefs: accepted,
        ),
        isTrue,
      );
    });

    test('iOS: not determined and denied are not', () async {
      expect(
        await check(AuthorizationStatus.notDetermined, isIOS: true),
        isFalse,
      );
      expect(await check(AuthorizationStatus.denied, isIOS: true), isFalse);
    });
  });

  test('a getToken failure during sign-out still deletes the local token',
      () async {
    build();
    when(() => messaging.getToken()).thenThrow(Exception('APNs not ready'));

    await service.unregister();

    expect(calls, ['deleteToken']);
  });

  test('a late unregister does nothing once another account signed in',
      () async {
    build();
    await service.start();
    await pumpEventQueue();
    final getToken = Completer<String?>();
    when(() => messaging.getToken()).thenAnswer((_) => getToken.future);
    calls.clear();

    // Gives up after the timeout; the token answers only later.
    await service.unregister();
    session.signIn('user-b');
    await pumpEventQueue();
    calls.clear();
    getToken.complete('token-1');
    await pumpEventQueue();

    // Only the next account's own registration: no unregister, no deletion.
    expect(calls, isNot(contains('unregister_device_token')));
    expect(calls, isNot(contains('deleteToken')));
  });

  test('a registration in progress does not outlive the sign-out', () async {
    build();
    gate = Completer<bool>();

    final registering = service.registerIfAllowed();
    await pumpEventQueue();
    await service.unregister();
    gate!.complete(true);
    await registering;

    expect(calls, ['unregister_device_token', 'deleteToken']);
  });

  test(
      'a sign-out that timed out deletes the token before the next sign-in '
      'registers', () async {
    build();
    await service.start();
    await pumpEventQueue();
    when(() => messaging.getToken())
        .thenAnswer((_) => Completer<String>().future);
    await service.unregister();
    expect(calls, isNot(contains('deleteToken')));
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    calls.clear();

    session.signIn('user-b');
    await pumpEventQueue();

    expect(calls, ['deleteToken', 'register_device_token']);
  });

  group('FCM stays off until the user opted in', () {
    test('is turned on right before the first token request', () async {
      build();
      autoInit = false;

      await service.registerIfAllowed();

      verifyInOrder([
        () => messaging.setAutoInitEnabled(true),
        () => messaging.getToken(),
      ]);
    });

    test('is never turned on, nor asked for a token, without consent',
        () async {
      build();
      autoInit = false;
      granted = false;

      await service.registerIfAllowed();

      verifyNever(() => messaging.setAutoInitEnabled(any()));
      verifyNever(() => messaging.getToken());
    });

    test('a sign-out without a token contacts nothing', () async {
      build();
      autoInit = false;

      await service.unregister();

      verifyNever(() => messaging.getToken());
      verifyNever(() => messaging.deleteToken());
      expect(calls, isEmpty);
    });

    test('is turned off, then the token deleted, at sign-out', () async {
      build();

      await service.unregister();

      verifyInOrder([
        () => messaging.setAutoInitEnabled(false),
        () => messaging.deleteToken(),
      ]);
      expect(autoInit, isFalse);
    });

    test('is turned off when the session is lost', () async {
      build();
      await service.start();
      await pumpEventQueue();

      session.signOut();
      await pumpEventQueue();

      verify(() => messaging.setAutoInitEnabled(false)).called(1);
      expect(autoInit, isFalse);
    });
  });

  test('an offline sign-out deletes the token at the next sign-in', () async {
    build();
    await service.start();
    await pumpEventQueue();
    rpcError = Exception('offline');
    when(() => messaging.deleteToken()).thenThrow(Exception('offline'));
    await service.unregister();
    rpcError = null;
    when(() => messaging.deleteToken()).thenAnswer((_) async {
      calls.add('deleteToken');
    });
    calls.clear();

    session.signIn('user-b');
    await pumpEventQueue();

    expect(calls, ['deleteToken', 'register_device_token']);
  });

  test('a token left by a failed sign-out is deleted at the next launch',
      () async {
    build();
    await service.start();
    await pumpEventQueue();
    rpcError = Exception('offline');
    when(() => messaging.deleteToken()).thenThrow(Exception('offline'));
    await service.unregister();
    await service.dispose();

    // The app restarts: a new service, another account, no consent.
    rpcError = null;
    when(() => messaging.deleteToken()).thenAnswer((_) async {
      calls.add('deleteToken');
    });
    granted = false;
    calls.clear();
    build(userId: 'user-b');
    await service.start();
    await pumpEventQueue();

    expect(calls, ['deleteToken']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.cleanupPendingKey), isFalse);
  });

  test('a registered token is taken back even with FCM off at launch',
      () async {
    SharedPreferences.setMockInitialValues({
      PushTokenService.registeredKey: true,
    });
    build(userId: 'user-b');
    autoInit = false;
    granted = false;

    await service.registerIfAllowed();

    expect(calls, contains('deleteToken'));
  });

  test('a failed withdrawal leaves the cleanup pending', () async {
    build();
    await service.registerIfAllowed();
    granted = false;
    rpcError = Exception('offline');
    when(() => messaging.deleteToken()).thenThrow(Exception('offline'));

    await service.registerIfAllowed();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.cleanupPendingKey), isTrue);
  });

  test('a failed cleanup stays pending for the next launch', () async {
    build();
    await service.start();
    await pumpEventQueue();
    when(() => messaging.deleteToken()).thenThrow(Exception('offline'));
    await service.unregister();
    // Still offline at the next sign-in: nothing is registered either.
    rpcError = Exception('offline');
    session.signIn('user-b');
    await pumpEventQueue();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.cleanupPendingKey), isTrue);
  });

  test(
      'on iOS the token refresh completes a registration whose first '
      'getToken failed (APNs token not ready)', () async {
    build();
    when(() => messaging.getToken()).thenThrow(Exception('apns-token-not-set'));
    await service.start();
    await pumpEventQueue();
    expect(registerParams, isEmpty);

    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    tokenRefresh.add('token-1');
    await pumpEventQueue();

    expect(registerParams.map((p) => p['p_token']), ['token-1']);
  });

  test('a successful registration clears the pending cleanup', () async {
    SharedPreferences.setMockInitialValues({
      PushTokenService.cleanupPendingKey: true,
    });
    build();

    await service.registerIfAllowed();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.cleanupPendingKey), isFalse);
  });

  test('a lost session whose token cannot be deleted stays pending', () async {
    build();
    await service.start();
    await pumpEventQueue();
    when(() => messaging.deleteToken()).thenThrow(Exception('offline'));

    session.signOut();
    await pumpEventQueue();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(PushTokenService.cleanupPendingKey), isTrue);
  });
}
