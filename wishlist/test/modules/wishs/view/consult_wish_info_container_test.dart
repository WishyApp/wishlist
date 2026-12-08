import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_info_container.dart';
import 'package:wishlist/shared/currency/exchange_rates.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/infra/wish_taken_by_user_service.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_taken_by_user/wish_taken_by_user.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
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

  testWidgets(
      'a member keeps a cancel button for a booking made before joining the '
      'wishlist', (tester) async {
    final session = FakeAuthSession(userId: 'user-a');
    addTearDown(session.close);

    await tester.pumpApp(
      ConsultWishInfoContainer(
        wish: fakeWish1.copyWith(
          takenByUser: [
            WishTakenByUser(
              userId: 'user-a',
              wishId: fakeWish1.id,
              quantity: 1,
              createdAt: DateTime(2026, 11, 2),
              updatedAt: DateTime(2026, 11, 2),
            ),
          ].lock,
        ),
        descriptionText: '',
        ownerReceivedQuantity: 0,
        isMyWishlist: true,
      ),
      overrides: [supabaseClientProvider.overrideWithValue(session.client)],
    );
    await tester.pump();

    expect(find.text('Annuler ma réservation'), findsWidgets);
  });

  testWidgets('an invitee of the wishlist is not offered to give the wish',
      (tester) async {
    final session = FakeAuthSession(userId: 'user-a');
    addTearDown(session.close);

    await tester.pumpApp(
      ConsultWishInfoContainer(
        wish: fakeWish1,
        descriptionText: '',
        ownerReceivedQuantity: 0,
        canBook: false,
      ),
      overrides: [supabaseClientProvider.overrideWithValue(session.client)],
    );
    await tester.pump();

    expect(find.text("Je veux l'offrir"), findsNothing);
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

    MockWishService ownerWishService({Future<void> Function()? onSave}) {
      final wishService = MockWishService();
      when(
        () => wishService.setFavourite(
          any(),
          isFavourite: any(named: 'isFavourite'),
        ),
      ).thenAnswer((_) => onSave?.call() ?? Future.value());
      return wishService;
    }

    testWidgets('owner taps the empty heart to make the wish a favourite',
        (tester) async {
      final wishService = ownerWishService();
      await pumpInfo(
        tester,
        isFavourite: false,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      verify(() => wishService.setFavourite(fakeWish1.id, isFavourite: true))
          .called(1);
      // Optimistic: filled before the realtime stream confirms it.
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('owner taps the filled heart to remove the favourite',
        (tester) async {
      final wishService = ownerWishService();
      await pumpInfo(
        tester,
        isFavourite: true,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();

      verify(() => wishService.setFavourite(fakeWish1.id, isFavourite: false))
          .called(1);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    });

    testWidgets('a second tap while saving is ignored', (tester) async {
      final pending = Completer<void>();
      final wishService = ownerWishService(onSave: () => pending.future);
      await pumpInfo(
        tester,
        isFavourite: false,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();

      verify(
        () => wishService.setFavourite(
          any(),
          isFavourite: any(named: 'isFavourite'),
        ),
      ).called(1);
      expect(find.byIcon(Icons.favorite), findsOneWidget);

      pending.complete();
      await tester.pump();
    });

    testWidgets('a failed save rolls the heart back and shows the error',
        (tester) async {
      final wishService = ownerWishService(
        onSave: () => Future.error(Exception('network')),
      );
      await pumpInfo(
        tester,
        isFavourite: false,
        isMyWishlist: true,
        wishService: wishService,
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(
        find.text('Une erreur est survenue, veuillez réessayer.'),
        findsOneWidget,
      );
    });

    testWidgets('owner heart has a tooltip describing its action',
        (tester) async {
      await pumpInfo(tester, isFavourite: false, isMyWishlist: true);

      expect(find.byTooltip('Ajouter aux favoris'), findsOneWidget);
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

  group('converted price hint', () {
    Future<void> pumpPrice(
      WidgetTester tester, {
      required Wish wish,
      required ExchangeRates rates,
      String viewer = 'EUR',
      bool profileCurrencyLoaded = true,
    }) async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      await tester.pumpApp(
        ConsultWishInfoContainer(
          wish: wish,
          descriptionText: '',
          ownerReceivedQuantity: 0,
        ),
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          ...currencyOverrides(
            currency: viewer,
            rates: rates,
            profileCurrencyLoaded: profileCurrencyLoaded,
          ),
        ],
      );
      await tester.pump();
      await tester.pump();
    }

    const rates = ExchangeRates({'USD': 1.0, 'EUR': 0.92});
    final usdWish =
        fakeWish1.copyWith(price: const Optional.value(30), currency: 'USD');

    testWidgets('shows the converted amount under a foreign price',
        (tester) async {
      await pumpPrice(tester, wish: usdWish, rates: rates);

      expect(find.text('30,00\u00a0USD'), findsOneWidget);
      expect(find.text('\u2248 27,60\u00a0\u20ac'), findsOneWidget);
      expect(
        find.bySemanticsLabel('environ 27,60\u00a0\u20ac'),
        findsOneWidget,
      );
    });

    testWidgets('shows nothing extra for the viewer currency', (tester) async {
      await pumpPrice(
        tester,
        wish: fakeWish1.copyWith(price: const Optional.value(30)),
        rates: rates,
      );

      expect(find.textContaining('\u2248'), findsNothing);
    });

    testWidgets('shows nothing while the profile currency is loading',
        (tester) async {
      await pumpPrice(
        tester,
        wish: usdWish,
        rates: rates,
        profileCurrencyLoaded: false,
      );

      expect(find.textContaining('\u2248'), findsNothing);
    });

    testWidgets('shows nothing while no rate is known', (tester) async {
      await pumpPrice(tester, wish: usdWish, rates: ExchangeRates.empty);

      expect(find.textContaining('\u2248'), findsNothing);
    });

    testWidgets('shows nothing when the source currency has no rate',
        (tester) async {
      await pumpPrice(
        tester,
        wish: usdWish,
        rates: const ExchangeRates({'EUR': 0.92}),
      );

      expect(find.textContaining('\u2248'), findsNothing);
    });

    testWidgets('shows nothing for a wish without price', (tester) async {
      await pumpPrice(
        tester,
        wish: fakeWish1.copyWith(
          price: const Optional.value(null),
          currency: 'USD',
        ),
        rates: rates,
      );

      expect(find.textContaining('\u2248'), findsNothing);
    });
  });

  group('receipt request of a booker', () {
    Future<void> pumpOwnerInfo(
      WidgetTester tester, {
      required List<ReceiptRequest> pending,
    }) async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      await tester.pumpApp(
        ConsultWishInfoContainer(
          wish: fakeWish1,
          descriptionText: '',
          ownerReceivedQuantity: 0,
          isMyWishlist: true,
        ),
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          pendingReceiptRequestsProvider
              .overrideWith((ref) => Stream.value(pending)),
        ],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('owner can mark the wish received when nobody asks',
        (tester) async {
      await pumpOwnerInfo(tester, pending: const []);

      expect(find.text('Marquer comme complété'), findsWidgets);
    });

    testWidgets('keeps marking it while a booker waits for an answer',
        (tester) async {
      await pumpOwnerInfo(
        tester,
        pending: [
          ReceiptRequest(
            id: 'request-1',
            bookerId: fakeFriendUserId1,
            wishId: fakeWish1.id,
            ownerId: 'user-a',
            bookerPseudo: 'Bob',
            ownerPseudo: 'Alice',
            requestedAt: fakeNow,
          ),
        ],
      );

      // Ticking every booking answers the request (server trigger)
      expect(find.text('Marquer comme complété'), findsWidgets);
    });
  });
}
