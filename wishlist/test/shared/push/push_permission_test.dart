import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/push/push_token_service.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../fixtures/mock_supabase.dart';
import '../../pump_app.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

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
  late _MockMessaging messaging;
  late List<String> calls;

  Future<PushPermission> build({
    required bool isIOS,
    AuthorizationStatus system = AuthorizationStatus.notDetermined,
    Map<String, Object> prefs = const {},
    VoidCallback? onChanged,
    DateTime Function()? now,
    int sdk = 34,
    String? userId = 'me',
    AuthorizationStatus afterRequest = AuthorizationStatus.authorized,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    var current = system;
    when(() => messaging.getNotificationSettings())
        .thenAnswer((_) async => _settings(current));
    when(() => messaging.requestPermission()).thenAnswer((_) async {
      calls.add('request');
      current = afterRequest;
      return _settings(afterRequest);
    });
    return PushPermission(
      messaging,
      await SharedPreferences.getInstance(),
      isIOS: isIOS,
      userId: userId,
      registerIfAllowed: () async => calls.add('register'),
      onChanged: onChanged,
      now: now,
      androidSdkInt: () async => sdk,
      openNotificationSettings: () async => calls.add('settings'),
    );
  }

  setUp(() {
    messaging = _MockMessaging();
    calls = [];
  });

  group('status on iOS', () {
    for (final (system, expected) in [
      (AuthorizationStatus.notDetermined, PushPermissionStatus.notAsked),
      (AuthorizationStatus.denied, PushPermissionStatus.denied),
    ]) {
      test('$system is $expected', () async {
        final permission = await build(isIOS: true, system: system);
        expect(await permission.status(), expected);
      });
    }

    for (final system in [
      AuthorizationStatus.authorized,
      AuthorizationStatus.provisional,
    ]) {
      test('$system and accepted by this account is granted', () async {
        final permission = await build(
          isIOS: true,
          system: system,
          prefs: {'push_permission_asked:me': true},
        );
        expect(await permission.status(), PushPermissionStatus.granted);
      });

      // A second account on an iPhone already authorized by the first.
      test('$system but not accepted by this account is notAsked', () async {
        final permission = await build(isIOS: true, system: system);
        expect(await permission.status(), PushPermissionStatus.notAsked);
      });

      test('$system, accepted by another account only, is notAsked', () async {
        final permission = await build(
          isIOS: true,
          system: system,
          prefs: {'push_permission_asked:someone-else': true},
        );
        expect(await permission.status(), PushPermissionStatus.notAsked);
      });
    }

    test('denied stays denied whatever the flag', () async {
      final permission = await build(
        isIOS: true,
        system: AuthorizationStatus.denied,
        prefs: {'push_permission_asked:me': true},
      );
      expect(await permission.status(), PushPermissionStatus.denied);
    });

    test('accepting the offer on an already authorized iPhone registers',
        () async {
      var changed = 0;
      final permission = await build(
        isIOS: true,
        system: AuthorizationStatus.authorized,
        onChanged: () => changed++,
      );
      expect(await permission.status(), PushPermissionStatus.notAsked);

      final result = await permission.request();

      // The system prompt is a no-op there; what counts is the record.
      expect(result, PushPermissionStatus.granted);
      expect(calls, ['request', 'register']);
      expect(changed, 1);
    });
  });

  group('status on Android', () {
    test('authorized and asked is granted', () async {
      final permission = await build(
        isIOS: false,
        system: AuthorizationStatus.authorized,
        prefs: {'push_permission_asked:me': true},
      );
      expect(await permission.status(), PushPermissionStatus.granted);
    });

    // Android 12 and below: notifications are on without any choice.
    test('authorized but never asked is not consent', () async {
      final permission =
          await build(isIOS: false, system: AuthorizationStatus.authorized);
      expect(await permission.status(), PushPermissionStatus.notAsked);
    });

    test('a flag restored from a backup does not hide a system never asked',
        () async {
      final permission = await build(
        isIOS: false,
        prefs: {'push_permission_asked:me': true},
      );
      expect(await permission.status(), PushPermissionStatus.notAsked);
    });

    test('the opt-in of another account is not inherited', () async {
      final permission = await build(
        isIOS: false,
        system: AuthorizationStatus.authorized,
        prefs: {'push_permission_asked:someone-else': true},
      );
      expect(await permission.status(), PushPermissionStatus.notAsked);
    });

    test('switched off after opting in is denied', () async {
      final permission = await build(
        isIOS: false,
        system: AuthorizationStatus.denied,
        prefs: {'push_permission_asked:me': true},
      );
      expect(await permission.status(), PushPermissionStatus.denied);
    });

    test('denied and never asked is notAsked', () async {
      final permission =
          await build(isIOS: false, system: AuthorizationStatus.denied);
      expect(await permission.status(), PushPermissionStatus.notAsked);
    });

    test('denied after asking is denied', () async {
      final permission = await build(
        isIOS: false,
        system: AuthorizationStatus.denied,
        prefs: {'push_permission_asked:me': true},
      );
      expect(await permission.status(), PushPermissionStatus.denied);
    });
  });

  test('request marks asked and registers', () async {
    var changed = 0;
    final permission = await build(isIOS: false, onChanged: () => changed++);
    await permission.request();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('push_permission_asked:me'), isTrue);
    expect(calls, ['request', 'register']);
    expect(changed, 1);
  });

  group('request when the notifications are off', () {
    test('Android 12 has no popup: opens the notification settings', () async {
      final permission = await build(
        isIOS: false,
        sdk: 32,
        system: AuthorizationStatus.denied,
        afterRequest: AuthorizationStatus.denied,
      );
      final result = await permission.request();
      expect(result, PushPermissionStatus.denied);
      expect(calls, ['request', 'register', 'settings']);
    });

    test('Android 13+ where the system refuses silently: opens the settings',
        () async {
      final permission = await build(
        isIOS: false,
        system: AuthorizationStatus.deniedPermanently,
        afterRequest: AuthorizationStatus.deniedPermanently,
      );
      await permission.request();
      expect(calls, ['request', 'register', 'settings']);
    });

    test('Android 13+ popup dismissed: deniedPermanently after, no settings',
        () async {
      final permission = await build(
        isIOS: false,
        afterRequest: AuthorizationStatus.deniedPermanently,
      );
      await permission.request();
      expect(calls, ['request', 'register']);
    });

    test('Android 13+ refused in the popup: leaves the user alone', () async {
      final permission = await build(
        isIOS: false,
        afterRequest: AuthorizationStatus.denied,
      );
      await permission.request();
      expect(calls, ['request', 'register']);
    });

    test('Android 12 accepted: no settings', () async {
      final permission = await build(isIOS: false, sdk: 32);
      await permission.request();
      expect(calls, ['request', 'register']);
    });

    test('iOS never opens the settings', () async {
      final permission = await build(
        isIOS: true,
        sdk: 0,
        afterRequest: AuthorizationStatus.denied,
      );
      await permission.request();
      expect(calls, ['request', 'register']);
    });
  });

  group('without a signed-in account', () {
    test('request records nothing and asks nothing', () async {
      final permission = await build(isIOS: false, userId: null);
      await permission.request();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
      expect(calls, isEmpty);
    });

    test('markLater records nothing', () async {
      final permission = await build(isIOS: true, userId: null);
      await permission.markLater();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });
  });

  test('the Later pause is per account', () async {
    final permission = await build(
      isIOS: true,
      userId: 'other',
      prefs: {
        'push_permission_later_at:me': DateTime.now().millisecondsSinceEpoch,
      },
    );
    expect(permission.canOfferExplanation(), isTrue);
  });

  test('the legacy global keys are removed', () async {
    SharedPreferences.setMockInitialValues({
      'push_permission_asked': true,
      'push_permission_later_at': 1,
      'push_permission_asked:me': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await PushPermission.removeLegacyKeys(prefs);
    expect(prefs.getKeys(), {'push_permission_asked:me'});
  });

  group('the service follows the signed-in account', () {
    test('user-a opted in is granted, user-b is notAsked', () async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      SharedPreferences.setMockInitialValues({
        'push_permission_asked:user-a': true,
      });
      when(() => messaging.getNotificationSettings())
          .thenAnswer((_) async => _settings(AuthorizationStatus.authorized));
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          firebaseMessagingProvider.overrideWithValue(messaging),
          pushTokenServiceProvider.overrideWithValue(
            PushTokenService(
              messaging,
              session.client,
              isGranted: () async => false,
              locale: () => 'fr',
              platform: 'android',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      // The provider reads Platform: Android rules apply on the test host.
      final service =
          await container.read(pushPermissionServiceProvider.future);
      expect(await service.status(), PushPermissionStatus.granted);

      session.signIn('user-b');
      await pumpEventQueue();
      final next = await container.read(pushPermissionServiceProvider.future);
      expect(next, isNot(same(service)));
      expect(await next.status(), PushPermissionStatus.notAsked);
    });
  });

  group('explanation cooldown', () {
    test('offered until Later, then not for 7 days', () async {
      var clock = DateTime(2026, 12, 8, 10);
      final permission = await build(isIOS: true, now: () => clock);
      expect(permission.canOfferExplanation(), isTrue);

      await permission.markLater();
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getInt('push_permission_later_at:me'),
        clock.millisecondsSinceEpoch,
      );
      expect(permission.canOfferExplanation(), isFalse);

      clock = clock.add(const Duration(days: 6, hours: 23));
      expect(permission.canOfferExplanation(), isFalse);
      clock = clock.add(const Duration(hours: 1));
      expect(permission.canOfferExplanation(), isTrue);
    });

    test('a clock set back before Later offers again', () async {
      final permission = await build(
        isIOS: true,
        now: () => DateTime(2026, 12, 8),
        prefs: {
          'push_permission_later_at:me':
              DateTime(2026, 12, 9).millisecondsSinceEpoch,
        },
      );
      expect(permission.canOfferExplanation(), isTrue);
    });
  });

  group('maybeAskPushPermission', () {
    Future<void> pump(
      WidgetTester tester,
      PushPermissionStatus status,
      PushPermission permission,
    ) async {
      await tester.pumpApp(
        Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => maybeAskPushPermission(
              context,
              ref,
              PushAskReason.friendRequestSent,
              pseudo: 'Léa',
            ),
            child: const Text('go'),
          ),
        ),
        overrides: [
          pushPermissionProvider.overrideWith((ref) async => status),
          pushPermissionServiceProvider.overrideWith((ref) async => permission),
        ],
      );
    }

    for (final status in [
      PushPermissionStatus.granted,
      PushPermissionStatus.denied,
    ]) {
      testWidgets('shows nothing when $status', (tester) async {
        final permission = await build(isIOS: true);
        await pump(tester, status, permission);
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(find.text('Activer'), findsNothing);
        expect(find.text('Turn on'), findsNothing);
      });
    }

    testWidgets('shows the sheet when notAsked, Activate requests',
        (tester) async {
      final permission = await build(isIOS: true);
      await pump(tester, PushPermissionStatus.notAsked, permission);
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Léa'), findsOneWidget);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(calls, ['request', 'register']);
      expect(find.text('Activer'), findsNothing);
    });

    testWidgets('Later closes without asking the system', (tester) async {
      final permission = await build(isIOS: true);
      await pump(tester, PushPermissionStatus.notAsked, permission);
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SecondaryButton));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.text('Plus tard'), findsNothing);
    });

    testWidgets('after Later, the next trigger shows nothing', (tester) async {
      final permission = await build(isIOS: true);
      await pump(tester, PushPermissionStatus.notAsked, permission);
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SecondaryButton));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('push_permission_later_at:me'), isNotNull);

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.byType(SecondaryButton), findsNothing);
    });

    testWidgets('closing the sheet counts as Later', (tester) async {
      final permission = await build(isIOS: true);
      await pump(tester, PushPermissionStatus.notAsked, permission);
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.byType(SecondaryButton), findsOneWidget);
      // Tap on the barrier, above the sheet.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(SecondaryButton), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('push_permission_later_at:me'), isNotNull);
      expect(calls, isEmpty);
    });

    testWidgets('offered again once the cooldown is over', (tester) async {
      final permission = await build(
        isIOS: true,
        prefs: {
          'push_permission_later_at:me': DateTime.now()
              .subtract(const Duration(days: 8))
              .millisecondsSinceEpoch,
        },
      );
      await pump(tester, PushPermissionStatus.notAsked, permission);
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.byType(SecondaryButton), findsOneWidget);
    });
  });
}
