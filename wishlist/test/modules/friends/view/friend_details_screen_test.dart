import 'dart:io';

import 'package:adaptive_test/adaptive_test.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/completed_wishes/view/completed_wishes_screen.dart';
import 'package:wishlist/modules/friends/view/screens/friend_details_screen.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/completed_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/friend_details_realtime_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/birthday.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/friend_details/friend_details.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/wishlist_card.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../fixtures/mock_supabase.dart';
import '../../../pump_app.dart';

/// Noon, [days] calendar days ago: the formatter counts calendar days, and
/// 24 h periods would cross a day boundary around a change of time
DateTime _daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days, 12);
}

/// A wish of the friend, completed [daysAgo] days ago (relative to now, so
/// that the date shown in the goldens does not change over time)
CompletedWishWithDetails _completedWish(
  int id, {
  String? name,
  int daysAgo = 0,
  int quantity = 1,
}) {
  return CompletedWishWithDetails(
    wish: Wish(
      id: id,
      createdAt: fakeCreatedAt,
      name: name ?? 'Wish $id',
      description: '',
      quantity: quantity,
      wishlistId: fakeWishlist1.id,
      updatedBy: fakeFriendUserId1,
      updatedAt: fakeUpdatedAt,
    ),
    fromWishlistId: fakeWishlist1.id,
    fromWishlistName: fakeWishlist1.name,
    ownerPseudo: fakeFriendProfile1.pseudo,
    ownerId: fakeFriendUserId1,
    completedAt: _daysAgo(daysAgo),
    quantity: quantity,
  );
}

/// The square of the shared wishlist: it has no text, only a label for screen
/// readers
Finder _createSharedWishlistTile(AppLocalizationsFr l10n) =>
    find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == l10n.createSharedWishlist,
    );

void main() {
  final l10n = AppLocalizationsFr();
  setUpAll(() => registerFallbackValue(const ISetConst<String>({})));

  testAdaptiveWidgets('$FriendDetailsScreen golden test',
      (tester, variant) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      windowConfig: variant,
      overrides: [
        ...friendDetailsScreenOverrides(
          friendId: fakeFriendUserId1,
          completedWishes: [
            _completedWish(1, name: 'Casque Sony WH-1000XM5'),
            _completedWish(2, name: 'Kindle Paperwhite', daysAgo: 3),
            _completedWish(3, name: 'Cafetière Bialetti', daysAgo: 14),
            _completedWish(4, name: 'Plaid en laine', daysAgo: 20, quantity: 2),
          ],
        ),
        // An accepted friend: the shared wishlist is offered
        friendshipsRealtimeOverride(),
      ],
    );

    await tester.pumpAndSettle();

    await tester.expectGolden<FriendDetailsScreen>(variant);
  });

  testAdaptiveWidgets('$FriendDetailsScreen when empty',
      (tester, variant) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      windowConfig: variant,
      overrides: friendDetailsScreenOverrides(
        friendId: fakeFriendUserId1,
        friendDetails: fakeFriendDetailsEmpty,
      ),
    );

    await tester.pumpAndSettle();

    await tester.expectGolden<FriendDetailsScreen>(variant, suffix: 'empty');
  });

  group('birthday', () {
    // Friday, October 23, 2026
    final today = DateTime(2026, 10, 23, 15);

    Future<void> pumpDetails(
      WidgetTester tester, {
      Map<String, Birthday>? birthdays,
      bool overrideBirthdays = true,
      List<Override> extraOverrides = const [],
    }) {
      return tester.pumpPushedScreen(
        const FriendDetailsScreen(friendId: fakeFriendUserId1),
        overrides: [
          ...friendDetailsScreenOverrides(
            friendId: fakeFriendUserId1,
            now: today,
            birthdays: birthdays,
            overrideBirthdays: overrideBirthdays,
          ),
          ...extraOverrides,
        ],
      );
    }

    testWidgets('shows the date and the countdown within 30 days',
        (tester) async {
      await pumpDetails(
        tester,
        birthdays: {fakeFriendUserId1: const Birthday(month: 10, day: 28)},
      );

      expect(find.text('28 oct. · dans 5 j'), findsOneWidget);
      expect(find.byIcon(Icons.cake_rounded), findsOneWidget);
    });

    // (month, day, expected line): the countdown stops after 30 days
    const lines = [
      (10, 24, '24 oct. · demain'),
      (10, 23, "23 oct. · aujourd'hui !"),
      (11, 22, '22 nov. · dans 30 j'),
      (11, 23, '23 novembre'),
    ];
    for (final (month, day, line) in lines) {
      testWidgets('shows "$line"', (tester) async {
        await pumpDetails(
          tester,
          birthdays: {
            fakeFriendUserId1: Birthday(month: month, day: day),
          },
        );

        expect(find.text(line), findsOneWidget);
      });
    }

    testWidgets('shows nothing without a visible birthday', (tester) async {
      await pumpDetails(tester);

      expect(find.byIcon(Icons.cake_rounded), findsNothing);
      expect(find.text(fakeFriendDetails.appUser.profile.pseudo), findsWidgets);
    });

    testWidgets('shows the page when the birthdays fail to load',
        (tester) async {
      final userService = MockUserService();
      when(() => userService.getVisibleBirthdays(any()))
          .thenThrow(Exception('boom'));

      await pumpDetails(
        tester,
        overrideBirthdays: false,
        extraOverrides: [
          emptyFriendshipsRealtimeOverride(),
          userServiceProvider.overrideWithValue(userService),
        ],
      );

      expect(find.byIcon(Icons.cake_rounded), findsNothing);
      expect(find.text(fakeFriendDetails.appUser.profile.pseudo), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not overflow with a long pseudo on a small screen',
        (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      await pumpDetails(
        tester,
        birthdays: {fakeFriendUserId1: const Birthday(month: 10, day: 28)},
        extraOverrides: [
          friendDetailsRealtimeOverride(
            fakeFriendUserId1,
            friendDetails: FriendDetails(
              appUser: AppUser(
                profile: const Profile(
                  id: fakeFriendUserId1,
                  pseudo: 'Un pseudo vraiment beaucoup trop long pour la page',
                ),
                user: fakeFriendAppUser1.user,
              ),
              mutualFriends: const ISetConst({}),
              publicWishlists: const IListConst([]),
              nbWishlists: 0,
              nbWishs: 0,
            ),
          ),
          // An accepted friend: the shared wishlist square takes its room
          friendshipsRealtimeOverride(),
        ],
      );

      expect(find.textContaining('28 oct.'), findsOneWidget);
      expect(_createSharedWishlistTile(l10n), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // The shared wishlist square leaves little room: on a common screen, the
    // longest countdown line still shows whole, not cut by an ellipsis
    testWidgets('shows the whole countdown next to the shared wishlist tile',
        (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(393, 852);
      addTearDown(tester.view.reset);

      await pumpDetails(
        tester,
        birthdays: {fakeFriendUserId1: const Birthday(month: 11, day: 22)},
        extraOverrides: [friendshipsRealtimeOverride()],
      );

      expect(_createSharedWishlistTile(l10n), findsOneWidget);
      final line = tester.renderObject<RenderParagraph>(
        find.text('22 nov. · dans 30 j'),
      );
      expect(line.didExceedMaxLines, isFalse);
    });
  });

  testWidgets('$FriendDetailsScreen hides the completed wishes when none',
      (tester) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      overrides: friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.friendCompletedWishesTitle), findsNothing);
    expect(find.text(l10n.seeAllCompletedWishes), findsNothing);
  });

  testWidgets('$FriendDetailsScreen shows the most recent completed wishes',
      (tester) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      overrides: friendDetailsScreenOverrides(
        friendId: fakeFriendUserId1,
        // Most recent first, as the query returns them
        completedWishes: [
          for (var id = 1; id <= 12; id++) _completedWish(id, daysAgo: id),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.friendCompletedWishesTitle), findsOneWidget);
    for (var id = 1; id <= 10; id++) {
      expect(find.text('Wish $id'), findsOneWidget);
    }
    expect(find.text('Wish 11'), findsNothing);
    expect(find.text('Wish 12'), findsNothing);
    expect(find.text('Hier'), findsOneWidget);
    expect(find.text('Il y a 3 jours'), findsOneWidget);

    final firstCard = tester.getTopLeft(find.text('Wish 1'));
    final secondCard = tester.getTopLeft(find.text('Wish 2'));
    expect(secondCard.dx, greaterThan(firstCard.dx));
    expect(secondCard.dy, firstCard.dy);
  });

  testWidgets(
      '$FriendDetailsScreen opens all the completed wishes of the friend, '
      'read-only', (tester) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      overrides: friendDetailsScreenOverrides(
        friendId: fakeFriendUserId1,
        completedWishes: [
          for (var id = 1; id <= 12; id++) _completedWish(id, daysAgo: id),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.seeAllCompletedWishes));
    await tester.pumpAndSettle();

    final screen = tester.widget<CompletedWishesScreen>(
      find.byType(CompletedWishesScreen),
    );
    expect(screen.userId, fakeFriendUserId1);
    expect(find.text('Wish 1'), findsOneWidget);
    // The friend's completed wishes cannot be changed from here
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  group('name for friends', () {
    Future<void> pumpDetails(WidgetTester tester, Map<String, String> names) {
      return tester.pumpPushedScreen(
        const FriendDetailsScreen(friendId: fakeFriendUserId1),
        overrides: [
          ...friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
          visibleFriendNamesOverride(names: names),
        ],
      );
    }

    testWidgets('shows the name for friends with the pseudo under it',
        (tester) async {
      await pumpDetails(tester, {fakeFriendUserId1: 'Alice Martin'});

      expect(find.text('Alice Martin'), findsOneWidget);
      expect(
        find.text('@${fakeFriendDetails.appUser.profile.pseudo}'),
        findsOneWidget,
      );
    });

    testWidgets('a pull-to-refresh shows a changed name for friends',
        (tester) async {
      var loads = 0;
      await tester.pumpPushedScreen(
        const FriendDetailsScreen(friendId: fakeFriendUserId1),
        overrides: [
          ...friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
          visibleFriendNamesProvider.overrideWith((ref) async {
            loads++;
            return (
              userId: ref.watch(currentUserIdProvider),
              names: {
                fakeFriendUserId1: loads == 1 ? 'Alice M.' : 'Alice Martin',
              },
            );
          }),
        ],
      );
      expect(find.text('Alice M.'), findsOneWidget);

      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();

      expect(find.text('Alice Martin'), findsOneWidget);
      expect(find.text('Alice M.'), findsNothing);
    });

    testWidgets('shows the pseudo alone without a name for friends',
        (tester) async {
      await pumpDetails(tester, const {});

      expect(find.text(fakeFriendDetails.appUser.profile.pseudo), findsWidgets);
      expect(find.textContaining('@'), findsNothing);
    });
  });

  group("the wish screen shows the friend's received quantity", () {
    final receivedTwice = _completedWish(1, name: 'Plaid', quantity: 2);

    /// The friend's completed wishes, the wish itself, its wishlist archived
    /// (so its owner is unknown) and no receipt of the current user's
    List<Override> overrides() => [
          ...friendDetailsScreenOverrides(
            friendId: fakeFriendUserId1,
            completedWishes: [receivedTwice],
          ),
          watchWishByIdOverride(1, wish: receivedTwice.wish),
          watchWishlistByIdOverride(
            receivedTwice.wish.wishlistId,
            isDeleted: true,
          ),
          completedWishesRealtimeProvider.overrideWith(
            (ref) => Stream.value(const IListConst([])),
          ),
        ];

    testWidgets('from the carousel', (tester) async {
      await tester.pumpRouterApp(
        FriendDetailsRoute(fakeFriendUserId1).location,
        overrides: overrides(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plaid'));
      await tester.pumpAndSettle();

      expect(find.byType(ConsultWishScreen), findsOneWidget);
      expect(find.text('x2'), findsOneWidget);
    });

    testWidgets('from all the completed wishes', (tester) async {
      await tester.pumpRouterApp(
        FriendCompletedWishesRoute(fakeFriendUserId1).location,
        overrides: overrides(),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Plaid'));
      await tester.pumpAndSettle();

      expect(find.byType(ConsultWishScreen), findsOneWidget);
      expect(find.text('x2'), findsOneWidget);
    });
  });

  testWidgets('$FriendDetailsScreen explains a load error and retries',
      (tester) async {
    var loads = 0;

    await tester.pumpPushedScreen(
      const FriendDetailsScreen(friendId: fakeFriendUserId1),
      overrides: [
        supabaseClientOverride(),
        friendDetailsRealtimeProvider(fakeFriendUserId1).overrideWith((ref) {
          loads++;
          return loads == 1
              ? Stream.error(
                  AppException(
                    statusCode: 500,
                    cause: const SocketException('Failed host lookup'),
                  ),
                )
              : Stream.value(fakeFriendDetails);
        }),
      ],
    );

    expect(find.text(l10n.networkErrorTitle), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(find.text(l10n.networkErrorTitle), findsNothing);
    expect(find.text(fakeFriendDetails.appUser.profile.pseudo), findsWidgets);
    // The loaded screen has a single Scaffold, besides the one of the test app
    expect(find.byType(Scaffold), findsNWidgets(2));
  });

  testWidgets(
      '$FriendDetailsScreen keeps the last wishlist above the home '
      'indicator', (tester) async {
    const bottomInset = 34.0;
    // Short enough for the list to scroll
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 400)
      ..padding = const FakeViewPadding(bottom: bottomInset)
      ..viewPadding = const FakeViewPadding(bottom: bottomInset);
    addTearDown(tester.view.reset);

    await tester.pumpPushedScreen(
      const FriendDetailsScreen(friendId: fakeFriendUserId1),
      overrides: friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
    await tester.pumpAndSettle();

    final lastWishlist = find.byType(WishlistCard).last;
    expect(
      tester.getBottomLeft(lastWishlist).dy,
      lessThanOrEqualTo(400 - bottomInset),
    );
  });

  group('a shared wishlist with the friend', () {
    testWidgets('is created from the square right of the profile',
        (tester) async {
      await tester.pumpRouterApp(
        FriendDetailsRoute(fakeFriendUserId1).location,
        overrides: [
          ...friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
          friendshipsRealtimeOverride(),
        ],
      );
      await tester.pumpAndSettle();

      await tester.tap(_createSharedWishlistTile(l10n));
      await tester.pumpAndSettle();

      final pseudo = fakeFriendDetails.appUser.profile.pseudo;
      expect(find.text(l10n.createSharedWishlistTitle(pseudo)), findsOneWidget);
    });

    // A node of its own, with the tap action: its label replaces the
    // semantics of the InkWell, and it was merged with the friend's name
    testWidgets('is created from a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpRouterApp(
        FriendDetailsRoute(fakeFriendUserId1).location,
        overrides: [
          ...friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
          friendshipsRealtimeOverride(),
        ],
      );
      await tester.pumpAndSettle();

      tester.semantics.tap(find.semantics.byLabel(l10n.createSharedWishlist));
      await tester.pumpAndSettle();

      final pseudo = fakeFriendDetails.appUser.profile.pseudo;
      expect(find.text(l10n.createSharedWishlistTitle(pseudo)), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('is not offered to someone who is not a friend',
        (tester) async {
      await tester.pumpRouterApp(
        FriendDetailsRoute(fakeFriendUserId1).location,
        overrides: [
          ...friendDetailsScreenOverrides(friendId: fakeFriendUserId1),
          emptyFriendshipsRealtimeOverride(),
        ],
      );
      await tester.pumpAndSettle();

      expect(_createSharedWishlistTile(l10n), findsNothing);
    });
  });

  testAdaptiveWidgets('$FriendDetailsScreen with a birthday',
      (tester, variant) async {
    await tester.pumpRouterApp(
      FriendDetailsRoute(fakeFriendUserId1).location,
      windowConfig: variant,
      overrides: friendDetailsScreenOverrides(
        friendId: fakeFriendUserId1,
        now: DateTime(2026, 10, 23, 15),
        birthdays: {fakeFriendUserId1: const Birthday(month: 10, day: 28)},
      ),
    );

    await tester.pumpAndSettle();

    await tester.expectGolden<FriendDetailsScreen>(variant, suffix: 'birthday');
  });
}
