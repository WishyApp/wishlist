import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishs/view/copy_wish.dart';
import 'package:wishlist/shared/infra/wishlists_realtime_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

void main() {
  final l10n = AppLocalizationsFr();

  Wishlist wishlist(
    int id,
    String name, {
    String owner = fakeCurrentUserId,
    WishlistInvitationStatus? myInvitation,
    bool isClosed = false,
  }) =>
      Wishlist(
        id: id,
        // The higher the id, the more recent
        createdAt: DateTime(2024, 1, id),
        name: name,
        idOwner: owner,
        color: fakeColorBlue,
        order: 0,
        isClosed: isClosed,
        updatedBy: owner,
        updatedAt: fakeUpdatedAt,
        collaborators: [
          if (myInvitation != null)
            WishlistCollaborator(
              id: 'row-$id',
              wishlistId: id,
              userId: fakeCurrentUserId,
              status: myInvitation,
              createdAt: fakeCreatedAt,
            ),
        ],
      );

  final friendWish = Wish(
    id: 42,
    createdAt: fakeCreatedAt,
    name: 'Vélo',
    description: 'Taille M, en bleu',
    price: 349.9,
    currency: 'USD',
    linkUrl: 'https://example.com/velo',
    isFavourite: true,
    quantity: 2,
    wishlistId: 10,
    updatedBy: fakeFriendUserId1,
    updatedAt: fakeUpdatedAt,
  );

  /// The state of the creation form opened by the copy, null until then.
  GoRouterState? createFormState;

  Future<void> pumpCopy(
    WidgetTester tester, {
    required Wish wish,
    required bool isMyWish,
    required List<Wishlist> wishlists,
  }) async {
    createFormState = null;
    await tester.pumpRouterApp(
      '/',
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        userServiceOverride(userId: fakeCurrentUserId),
        wishlistsRealtimeProvider
            .overrideWith((ref) => Stream.value(wishlists)),
      ],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () =>
                    copyWish(context, ref, wish: wish, isMyWish: isMyWish),
                child: const Text('copy'),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: 'wishlist/:wishlistId/create-wish',
              builder: (context, state) {
                createFormState = state;
                return const Scaffold(body: Text('create form'));
              },
            ),
          ],
        ),
      ],
    );
    await tester.tap(find.text('copy'));
    await tester.pumpAndSettle();
  }

  testWidgets(
      "adds someone else's wish to a wishlist of mine through the prefilled "
      'creation form', (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [
        wishlist(1, 'Noël'),
        wishlist(2, 'Coloc',
            owner: 'julie', myInvitation: WishlistInvitationStatus.accepted),
      ],
    );

    expect(find.text(l10n.addToMyWishes), findsOneWidget);
    expect(find.text(l10n.copyWishDescription), findsOneWidget);
    // The most recent wishlist I can add to, a collaborative one included
    expect(find.text('Coloc'), findsOneWidget);

    await tester.tap(find.text(l10n.continueButton).last);
    await tester.pumpAndSettle();

    expect(find.text('create form'), findsOneWidget);
    final state = createFormState!;
    expect(state.pathParameters['wishlistId'], '2');
    expect(state.uri.queryParameters, {
      'name': 'Vélo',
      'link': 'https://example.com/velo',
      'description': 'Taille M, en bleu',
      'price': '349.9',
      'currency': 'USD',
    });
    // No image to pass on
    expect(state.extra, isNull);
  });

  testWidgets('offers only the open wishlists I am a member of',
      (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [
        wishlist(1, 'Mine'),
        wishlist(2, 'Invited to',
            owner: 'julie', myInvitation: WishlistInvitationStatus.pending),
        wishlist(3, 'Of a friend', owner: fakeFriendUserId1),
        wishlist(4, 'Closed', isClosed: true),
      ],
    );

    // The only eligible one is preselected, the others are not offered
    expect(find.text('Mine'), findsOneWidget);
    await tester.tap(find.text('Mine'));
    await tester.pumpAndSettle();
    expect(find.text('Invited to'), findsNothing);
    expect(find.text('Of a friend'), findsNothing);
    expect(find.text('Closed'), findsNothing);
  });

  testWidgets('duplicates my own wish into its wishlist by default',
      (tester) async {
    await pumpCopy(
      tester,
      wish: fakeWish1,
      isMyWish: true,
      wishlists: [
        wishlist(1, 'Anniversaire'),
        wishlist(2, 'Plus récente'),
      ],
    );

    expect(find.text(l10n.duplicateWish), findsOneWidget);
    // Its own wishlist, although another one is more recent
    expect(find.text('Anniversaire'), findsOneWidget);

    await tester.tap(find.text(l10n.continueButton).last);
    await tester.pumpAndSettle();

    expect(createFormState!.pathParameters['wishlistId'], '1');
    expect(createFormState!.uri.queryParameters['name'], fakeWish1.name);
  });

  testWidgets('opens nothing when the dialog is cancelled', (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(1, 'Noël')],
    );

    await tester.tap(find.text(l10n.cancelButton).last);
    await tester.pumpAndSettle();

    expect(find.text('create form'), findsNothing);
    expect(createFormState, isNull);
  });

  testWidgets('explains when I have no wishlist to add the wish to',
      (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(3, 'Of a friend', owner: fakeFriendUserId1)],
    );

    expect(find.text(l10n.noWishlistToCopyTo), findsOneWidget);
    expect(find.text(l10n.continueButton), findsNothing);
  });
}
