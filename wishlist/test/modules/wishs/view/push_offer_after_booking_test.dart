import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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

/// Records the pops, to put them in order with the start of the offer.
class _PopRecorder extends NavigatorObserver {
  _PopRecorder(this.events);
  final List<String> events;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      events.add('pop');
}

/// Booking pops the wish screen: the notifications offer must still show,
/// with that screen gone, and the screen must really be gone.
void main() {
  late SharedPreferences prefs;
  late List<String> events;

  // The sheet closed by something else than the user (the dialog's second
  // pop landing on it) counts as "Later" and hides the offer for a week.
  void expectOfferNotDismissed() {
    expect(
      prefs.getKeys().where((k) => k.startsWith('push_permission_later_at')),
      isEmpty,
    );
  }

  setUpAll(() => registerFallbackValue(fakeWish1));

  Future<void> openWishScreen(WidgetTester tester, Wish wish) async {
    final session = FakeAuthSession(userId: 'user-a');
    addTearDown(session.close);
    final service = _MockWishTakenByUserService();
    when(
      () => service.wishTakenByUser(any(), quantity: any(named: 'quantity')),
    ).thenAnswer((_) async {});
    SharedPreferences.setMockInitialValues({});
    events = [];
    prefs = await SharedPreferences.getInstance();
    final permission = PushPermission(
      _MockMessaging(),
      prefs,
      isIOS: true,
      // An account, so that "Later" would really be recorded.
      userId: 'user-a',
      registerIfAllowed: () async {},
    );

    await tester.pumpRouterApp(
      '/',
      observers: [_PopRecorder(events)],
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
        pushPermissionProvider.overrideWith((ref) async {
          events.add('offer');
          return PushPermissionStatus.notAsked;
        }),
        pushPermissionServiceProvider.overrideWith((ref) async => permission),
      ],
    );
    await tester.pumpAndSettle();
    // Already loaded, like when the home cards watch them: the offer then
    // reaches the sheet in very few microtasks, the case that raced the
    // dialog's own pop. (The status is read once: loading it is its start.)
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await container.read(pushPermissionProvider.future);
    await container.read(pushPermissionServiceProvider.future);
    // Evaluated again when the offer reads it: that read is the offer's
    // start, recorded synchronously.
    container.invalidate(pushPermissionProvider);
    events.clear();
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
    expectOfferNotDismissed();
  });

  testWidgets('a booking with a quantity closes dialog and screen then offers',
      (tester) async {
    await openWishScreen(tester, fakeWish1.copyWith(quantity: 3));

    await tester.tap(find.text("Je veux l'offrir").last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton).last);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    // The offer starts once the dialog and then the wish screen are popped,
    // never in between (the dialog pops that screen after its handler).
    expect(events.sublist(0, 3), ['pop', 'pop', 'offer'], reason: '$events');
    expect(find.byType(ConsultWishInfoContainer), findsNothing);
    expect(find.text('Être prévenu ?'), findsOneWidget);
    expectOfferNotDismissed();
  });
}
