import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_members_section.dart';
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

void main() {
  final l10n = AppLocalizationsFr();
  late _MockRepository repository;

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
  });

  Future<void> pump(WidgetTester tester, Wishlist wishlist) async {
    await tester.pumpApp(
      SingleChildScrollView(child: WishlistMembersSection(wishlist: wishlist)),
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        watchProfileByIdProvider.overrideWith(
          (ref, userId) => Stream.value(Profile(id: userId, pseudo: 'Romain')),
        ),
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
  });

  testWidgets('a collaborator only sees the members', (tester) async {
    await pump(tester, wishlist(owner: 'romain'));

    expect(find.text('Julie'), findsOneWidget);
    expect(find.text(l10n.inviteFriends), findsNothing);
    expect(find.byTooltip(l10n.removeMember), findsNothing);
  });
}
