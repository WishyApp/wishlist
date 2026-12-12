// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/push/push_token_service.dart';

import '../../fixtures/mock_supabase.dart';

class MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

/// An rpc call that succeeds, or fails with [_error].
class FakeRpc extends Fake implements PostgrestFilterBuilder<dynamic> {
  FakeRpc({Object? error}) : _error = error;
  final Object? _error;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(dynamic value) onValue, {
    Function? onError,
  }) {
    final error = _error;
    final future =
        error == null ? Future<dynamic>.value() : Future<dynamic>.error(error);
    return future.then(onValue, onError: onError);
  }
}

NotificationSettings _settings(AuthorizationStatus status) =>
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
      providesAppNotificationSettings: AppleNotificationSetting.notSupported,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockFirebaseMessaging messaging;
  late FakeAuthSession session;
  late StreamController<String> tokenRefresh;
  late List<String> calls;
  late List<Map<String, dynamic>> registerParams;
  late PushTokenService service;
  Object? rpcError;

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
      return FakeRpc(error: rpcError);
    });
    service = PushTokenService(
      messaging,
      session.client,
      locale: () => 'fr',
      platform: 'ios',
      unregisterTimeout: const Duration(milliseconds: 50),
    );
    addTearDown(service.dispose);
  }

  setUp(() {
    calls = [];
    registerParams = [];
    rpcError = null;
    messaging = MockFirebaseMessaging();
    tokenRefresh = StreamController<String>.broadcast();
    addTearDown(tokenRefresh.close);
    when(() => messaging.onTokenRefresh).thenAnswer((_) => tokenRefresh.stream);
    when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
    when(() => messaging.deleteToken()).thenAnswer((_) async {
      calls.add('deleteToken');
    });
    when(() => messaging.getNotificationSettings()).thenAnswer(
      (_) async => _settings(AuthorizationStatus.authorized),
    );
  });

  test('registers with platform and locale when authorized and signed in',
      () async {
    build();

    await service.registerIfAllowed();

    expect(registerParams, [
      {'p_token': 'token-1', 'p_platform': 'ios', 'p_locale': 'fr'},
    ]);
  });

  test('registers when the permission is provisional', () async {
    build();
    when(() => messaging.getNotificationSettings()).thenAnswer(
      (_) async => _settings(AuthorizationStatus.provisional),
    );

    await service.registerIfAllowed();

    expect(registerParams, hasLength(1));
  });

  for (final status in [
    AuthorizationStatus.notDetermined,
    AuthorizationStatus.denied,
  ]) {
    test('does not register when $status', () async {
      build();
      when(() => messaging.getNotificationSettings())
          .thenAnswer((_) async => _settings(status));

      await service.registerIfAllowed();

      expect(calls, isEmpty);
    });
  }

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
    final settings = Completer<NotificationSettings>();
    when(() => messaging.getNotificationSettings())
        .thenAnswer((_) => settings.future);

    final registering = service.registerIfAllowed();
    await pumpEventQueue();
    await service.unregister();
    settings.complete(_authorized());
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
}

NotificationSettings _authorized() => const NotificationSettings(
      alert: AppleNotificationSetting.enabled,
      announcement: AppleNotificationSetting.notSupported,
      authorizationStatus: AuthorizationStatus.authorized,
      badge: AppleNotificationSetting.enabled,
      carPlay: AppleNotificationSetting.notSupported,
      lockScreen: AppleNotificationSetting.enabled,
      notificationCenter: AppleNotificationSetting.enabled,
      showPreviews: AppleShowPreviewSetting.always,
      timeSensitive: AppleNotificationSetting.notSupported,
      criticalAlert: AppleNotificationSetting.notSupported,
      sound: AppleNotificationSetting.enabled,
      providesAppNotificationSettings: AppleNotificationSetting.notSupported,
    );
