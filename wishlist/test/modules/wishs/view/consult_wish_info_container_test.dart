import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_info_container.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/infra/wish_taken_by_user_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/mock_supabase.dart';
import '../../../pump_app.dart';

class MockWishTakenByUserService extends Mock
    implements WishTakenByUserService {}

class MockWishService extends Mock implements WishService {}

void main() {
  testWidgets('tapping "give it" while signed out does nothing',
      (tester) async {
    final session = FakeAuthSession(userId: 'user-a');
    addTearDown(session.close);
    // Like the real service: throws without a signed-in user.
    final userService = MockUserService();
    when(userService.getCurrentUserId).thenThrow(StateError('signed out'));
    final wishTakenByUserService = MockWishTakenByUserService();

    await tester.pumpApp(
      ConsultWishInfoContainer(
        wish: fakeWish1,
        descriptionText: '',
        ownerReceivedQuantity: 0,
      ),
      overrides: [
        supabaseClientProvider.overrideWithValue(session.client),
        userServiceProvider.overrideWithValue(userService),
        wishTakenByUserServiceProvider
            .overrideWithValue(wishTakenByUserService),
      ],
    );
    await tester.pump();

    // The screen is still mounted while the router redirects.
    session.signOut();
    await tester.pump();
    await tester.tap(find.text("Je veux l'offrir").last);
    await tester.pump();

    expect(tester.takeException(), isNull);
    verifyZeroInteractions(wishTakenByUserService);
  });

  group('favourite heart', () {
    Future<void> pumpInfo(
      WidgetTester tester, {
      required bool isFavourite,
      required bool isMyWishlist,
      bool showActions = true,
      WishService? wishService,
    }) async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      await tester.pumpApp(
        ConsultWishInfoContainer(
          wish: fakeWish1.copyWith(isFavourite: isFavourite),
          descriptionText: '',
          ownerReceivedQuantity: 0,
          isMyWishlist: isMyWishlist,
          showActions: showActions,
        ),
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          if (wishService != null)
            wishServiceProvider.overrideWithValue(wishService),
        ],
      );
      await tester.pump();
    }

    testWidgets('friend sees a filled heart on a favourite wish',
        (tester) async {
      await pumpInfo(tester, isFavourite: true, isMyWishlist: false);

      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('friend sees no heart on a non-favourite wish', (tester) async {
      await pumpInfo(tester, isFavourite: false, isMyWishlist: false);

      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.byIcon(Icons.favorite_border), findsNothing);
    });

    testWidgets('owner sees an empty heart on a non-favourite wish',
        (tester) async {
      await pumpInfo(tester, isFavourite: false, isMyWishlist: true);

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    });

    testWidgets('owner taps the empty heart to make the wish a favourite',
        (tester) async {
      registerFallbackValue(fakeWish1);
      final wishService = MockWishService();
      when(() => wishService.updateWish(any()))
          .thenAnswer((invocation) async => fakeWish1);
      await pumpInfo(
        tester,
        isFavourite: false,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      final updated = verify(() => wishService.updateWish(captureAny()))
          .captured
          .single as Wish;
      expect(updated.id, fakeWish1.id);
      expect(updated.isFavourite, isTrue);
    });

    testWidgets('owner taps the filled heart to remove the favourite',
        (tester) async {
      registerFallbackValue(fakeWish1);
      final wishService = MockWishService();
      when(() => wishService.updateWish(any()))
          .thenAnswer((invocation) async => fakeWish1);
      await pumpInfo(
        tester,
        isFavourite: true,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();

      final updated = verify(() => wishService.updateWish(captureAny()))
          .captured
          .single as Wish;
      expect(updated.isFavourite, isFalse);
    });

    testWidgets("friend's tap on the heart changes nothing", (tester) async {
      final wishService = MockWishService();
      await pumpInfo(
        tester,
        isFavourite: true,
        isMyWishlist: false,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite), warnIfMissed: false);
      await tester.pump();

      verifyZeroInteractions(wishService);
    });

    testWidgets('read-only owner screen shows no empty heart', (tester) async {
      await pumpInfo(
        tester,
        isFavourite: false,
        isMyWishlist: true,
        showActions: false,
      );

      expect(find.byIcon(Icons.favorite_border), findsNothing);
    });
  });
}
