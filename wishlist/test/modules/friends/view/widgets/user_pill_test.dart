import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/modules/friends/view/widgets/user_pill.dart';
import 'package:wishlist/shared/infra/friendship_service.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/push/view/push_explanation_sheet.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/fake_providers.dart';
import '../../../../pump_app.dart';

class _MockFriendshipService extends Mock implements FriendshipService {}

class _MockMessaging extends Mock implements FirebaseMessaging {}

void main() {
  testWidgets(
    'the notifications offer still shows when the accepted pill is gone',
    (tester) async {
      final service = _MockFriendshipService();
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      // Like the realtime list: the request leaves as soon as it is accepted
      final accepted = Completer<void>();
      when(() => service.acceptFriendshipWith(any()))
          .thenAnswer((_) => accepted.future);
      SharedPreferences.setMockInitialValues({});
      final permission = PushPermission(
        _MockMessaging(),
        await SharedPreferences.getInstance(),
        isIOS: true,
        registerIfAllowed: () async {},
      );

      await tester.pumpApp(
        ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (context, show, _) => show
              ? UserPill(appUser: fakePendingAppUser, isRequest: true)
              : const SizedBox(),
        ),
        overrides: [
          supabaseClientOverride(userId: fakeCurrentUserId),
          friendshipServiceProvider.overrideWithValue(service),
          pushPermissionProvider
              .overrideWith((ref) async => PushPermissionStatus.notAsked),
          pushPermissionServiceProvider.overrideWith((ref) async => permission),
        ],
      );

      await tester.tap(find.byIcon(Icons.person_add_alt_1));
      await tester.pump();
      // The accepted request leaves the list while the call is answered
      visible.value = false;
      await tester.pump();
      accepted.complete();
      await tester.pumpAndSettle();

      expect(find.byType(UserPill), findsNothing);
      expect(find.byType(PushExplanationSheet), findsOneWidget);
    },
  );
}
