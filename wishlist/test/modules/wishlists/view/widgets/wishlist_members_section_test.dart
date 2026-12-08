import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_members_section.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/fake_providers.dart';
import '../../../../pump_app.dart';

class _MockRepository extends Mock implements WishlistCollaboratorRepository {}

/// Not the app color: the test tells them apart
const _wishlistColor = Color(0xFF00897B);

void main() {
  final l10n = AppLocalizationsFr();
  late _MockRepository repository;

  WishlistCollaborator member(int i) => WishlistCollaborator(
        id: 'row-m$i',
        wishlistId: 3,
        userId: 'member-$i',
        status: WishlistInvitationStatus.accepted,
        createdAt: fakeCreatedAt,
        profile: Profile(id: 'member-$i', pseudo: 'Member $i'),
      );

  Wishlist wishlist({required String owner}) => Wishlist(
        id: 3,
        createdAt: fakeCreatedAt,
        name: 'Crémaillère',
        idOwner: owner,
        color: fakeColorBlue,
        order: 0,
        updatedBy: owner,
        updatedAt: fakeUpdatedAt,
        collaborators: [
          WishlistCollaborator(
            id: 'row-1',
            wishlistId: 3,
            userId: 'julie',
            status: WishlistInvitationStatus.accepted,
            createdAt: fakeCreatedAt,
            profile: const Profile(id: 'julie', pseudo: 'Julie'),
          ),
          WishlistCollaborator(
            id: 'row-2',
            wishlistId: 3,
            userId: 'paul',
            status: WishlistInvitationStatus.pending,
            createdAt: fakeCreatedAt,
            profile: const Profile(id: 'paul', pseudo: 'Paul'),
          ),
        ],
      );

  setUp(() {
    repository = _MockRepository();
    when(
      () => repository.removeCollaborator(
        wishlistId: any(named: 'wishlistId'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => repository.inviteCollaborators(
        wishlistId: any(named: 'wishlistId'),
        userIds: any(named: 'userIds'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    Wishlist wishlist, {
    bool withFriends = false,
  }) async {
    // A router: the dialogs close through it
    await tester.pumpRouterApp(
      '/',
      routes: [
        GoRoute(
          path: '/',
          // Under the wishlist theme, as in the settings
          builder: (context, __) => Theme(
            data: Theme.of(context).copyWith(primaryColor: _wishlistColor),
            child: Scaffold(
              body: SingleChildScrollView(
                child: WishlistMembersSection(wishlist: wishlist),
              ),
            ),
          ),
        ),
      ],
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        watchProfileByIdProvider.overrideWith(
          (ref, userId) => Stream.value(Profile(id: userId, pseudo: 'Romain')),
        ),
        if (withFriends)
          friendshipsRealtimeOverride()
        else
          emptyFriendshipsRealtimeOverride(),
        wishlistCollaboratorRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the owner, the members and the pending invitations',
      (tester) async {
    await pump(tester, wishlist(owner: fakeCurrentUserId));

    expect(find.text('Romain'), findsOneWidget);
    expect(find.text(l10n.wishlistOwnerRole), findsOneWidget);
    expect(find.text('Julie'), findsOneWidget);
    expect(find.text('Paul'), findsOneWidget);
    expect(find.text(l10n.invitationPending), findsOneWidget);
  });

  testWidgets('lets the owner invite and remove', (tester) async {
    await pump(tester, wishlist(owner: fakeCurrentUserId));

    expect(find.text(l10n.inviteFriends), findsWidgets);
    expect(find.byTooltip(l10n.removeMember), findsOneWidget);
    expect(find.byTooltip(l10n.cancelInvitation), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.removeMember));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.removeMember).last);
    await tester.pumpAndSettle();

    verify(
      () => repository.removeCollaborator(wishlistId: 3, userId: 'julie'),
    ).called(1);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets(
      'closes the removal when the member already left: it is what the '
      'owner wanted', (tester) async {
    when(
      () => repository.removeCollaborator(
        wishlistId: any(named: 'wishlistId'),
        userId: any(named: 'userId'),
      ),
    ).thenThrow(
      AppException(
        statusCode: 400,
        cause: const PostgrestException(
          message: 'Collaborator not found or wishlist not owned by current '
              'user',
          code: 'P0001',
        ),
      ),
    );
    await pump(tester, wishlist(owner: fakeCurrentUserId));

    await tester.tap(find.byTooltip(l10n.removeMember));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.removeMember).last);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(l10n.genericError), findsNothing);
  });

  testWidgets('counts the places taken, pending invitations included',
      (tester) async {
    await pump(tester, wishlist(owner: fakeCurrentUserId));

    expect(
      find.text('3/${WishlistMembersSection.maxMembers}'),
      findsOneWidget,
    );
  });

  testWidgets('ticks the friends in the color of the wishlist', (tester) async {
    await pump(tester, wishlist(owner: fakeCurrentUserId), withFriends: true);

    await tester.tap(find.text(l10n.inviteFriends).first);
    await tester.pumpAndSettle();

    final box = tester.widget<CheckboxListTile>(
      find.byType(CheckboxListTile).first,
    );
    expect(box.activeColor, _wishlistColor);
  });

  testWidgets('invites the friends picked', (tester) async {
    await pump(tester, wishlist(owner: fakeCurrentUserId), withFriends: true);

    await tester.tap(find.text(l10n.inviteFriends).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(fakeFriendProfile1.pseudo));
    await tester.pump();
    await tester.tap(find.text(l10n.inviteButton).first);
    await tester.pumpAndSettle();

    verify(
      () => repository.inviteCollaborators(
        wishlistId: 3,
        userIds: [fakeFriendUserId1],
      ),
    ).called(1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('offers no invitation once the wishlist is full', (tester) async {
    final full = Wishlist.fromJson({
      ...wishlist(owner: fakeCurrentUserId).toJson(),
      'collaborators': [
        for (var i = 0; i < WishlistMembersSection.maxMembers - 1; i++)
          {...member(i).toJson(), 'profile': member(i).profile!.toJson()},
      ],
    });
    await pump(tester, full, withFriends: true);

    expect(find.text(l10n.inviteFriends), findsNothing);
  });

  testWidgets('lets pick no more friends than the places left', (tester) async {
    final oneLeft = Wishlist.fromJson({
      ...wishlist(owner: fakeCurrentUserId).toJson(),
      'collaborators': [
        for (var i = 0; i < WishlistMembersSection.maxMembers - 2; i++)
          {...member(i).toJson(), 'profile': member(i).profile!.toJson()},
      ],
    });
    await pump(tester, oneLeft, withFriends: true);

    // The last row, below the members
    await tester.ensureVisible(find.text(l10n.inviteFriends));
    await tester.tap(find.text(l10n.inviteFriends));
    await tester.pumpAndSettle();
    await tester.tap(find.text(fakeFriendProfile1.pseudo));
    await tester.pump();

    final boxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(boxes.map((box) => box.value), [true, false]);
    expect(boxes.map((box) => box.onChanged != null), [true, false]);
  });

  testWidgets('a collaborator only sees the members', (tester) async {
    await pump(tester, wishlist(owner: 'romain'));

    expect(find.text('Julie'), findsOneWidget);
    expect(find.text(l10n.inviteFriends), findsNothing);
    expect(find.byTooltip(l10n.removeMember), findsNothing);
  });
}
