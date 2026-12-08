import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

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
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    when(() => messaging.getNotificationSettings())
        .thenAnswer((_) async => _settings(system));
    when(() => messaging.requestPermission()).thenAnswer((_) async {
      calls.add('request');
      return _settings(AuthorizationStatus.authorized);
    });
    return PushPermission(
      messaging,
      await SharedPreferences.getInstance(),
      isIOS: isIOS,
      registerIfAllowed: () async => calls.add('register'),
      onChanged: onChanged,
    );
  }

  setUp(() {
    messaging = _MockMessaging();
    calls = [];
  });

  group('status on iOS', () {
    for (final (system, expected) in [
      (AuthorizationStatus.notDetermined, PushPermissionStatus.notAsked),
      (AuthorizationStatus.authorized, PushPermissionStatus.granted),
      (AuthorizationStatus.provisional, PushPermissionStatus.granted),
      (AuthorizationStatus.denied, PushPermissionStatus.denied),
    ]) {
      test('$system is $expected', () async {
        final permission = await build(isIOS: true, system: system);
        expect(await permission.status(), expected);
      });
    }
  });

  group('status on Android', () {
    test('authorized is granted', () async {
      final permission =
          await build(isIOS: false, system: AuthorizationStatus.authorized);
      expect(await permission.status(), PushPermissionStatus.granted);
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
        prefs: {'push_permission_asked': true},
      );
      expect(await permission.status(), PushPermissionStatus.denied);
    });
  });

  test('request marks asked and registers', () async {
    var changed = 0;
    final permission = await build(isIOS: false, onChanged: () => changed++);
    await permission.request();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('push_permission_asked'), isTrue);
    expect(calls, ['request', 'register']);
    expect(changed, 1);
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
  });
}
