import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_info_container.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/wish_taken_by_user_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/mock_supabase.dart';
import '../../../pump_app.dart';

class _MockWishTakenByUserService extends Mock
    implements WishTakenByUserService {}

class _MockMessaging extends Mock implements FirebaseMessaging {}

/// Booking pops the wish screen: the notifications offer must still show,
/// with that screen gone, and the screen must really be gone.
void main() {
  setUpAll(() => registerFallbackValue(fakeWish1));

  Future<void> openWishScreen(WidgetTester tester, Wish wish) async {
    final session = FakeAuthSession(userId: 'user-a');
    addTearDown(session.close);
    final service = _MockWishTakenByUserService();
    when(
      () => service.wishTakenByUser(any(), quantity: any(named: 'quantity')),
    ).thenAnswer((_) async {});
    SharedPreferences.setMockInitialValues({});
    final permission = PushPermission(
      _MockMessaging(),
      await SharedPreferences.getInstance(),
      isIOS: true,
      registerIfAllowed: () async {},
    );

    await tester.pumpRouterApp(
      '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/wish'),
              child: const Text('open'),
            ),
          ),
          routes: [
            GoRoute(
              path: 'wish',
              builder: (context, _) => Scaffold(
                body: ConsultWishInfoContainer(
                  wish: wish,
                  descriptionText: '',
                  ownerReceivedQuantity: 0,
                ),
              ),
            ),
          ],
        ),
      ],
      overrides: [
        supabaseClientProvider.overrideWithValue(session.client),
        wishTakenByUserServiceProvider.overrideWithValue(service),
        pushPermissionProvider
            .overrideWith((ref) async => PushPermissionStatus.notAsked),
        pushPermissionServiceProvider.overrideWith((ref) async => permission),
      ],
    );
    await tester.pumpAndSettle();
    // Already loaded, like when the home cards watch them: the offer then
    // reaches the sheet in very few microtasks, the case that raced the
    // dialog's own pop.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await container.read(pushPermissionProvider.future);
    await container.read(pushPermissionServiceProvider.future);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a direct booking closes the wish screen then offers', (
    tester,
  ) async {
    await openWishScreen(tester, fakeWish1);

    await tester.tap(find.text("Je veux l'offrir").last);
    await tester.pumpAndSettle();

    expect(find.byType(ConsultWishInfoContainer), findsNothing);
    expect(find.text('Être prévenu ?'), findsOneWidget);
  });

  testWidgets('a booking with a quantity closes dialog and screen then offers',
      (tester) async {
    await openWishScreen(tester, fakeWish1.copyWith(quantity: 3));

    await tester.tap(find.text("Je veux l'offrir").last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton).last);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ConsultWishInfoContainer), findsNothing);
    expect(find.text('Être prévenu ?'), findsOneWidget);
  });
}
