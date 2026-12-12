import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';
import 'package:wishlist/shared/widgets/wishlist_card.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

void main() {
  Wishlist wishlist({
    String owner = fakeCurrentUserId,
    WishlistInvitationStatus? collaboratorStatus,
    String collaborator = 'julie',
    bool canOwnerSeeTakenWish = true,
  }) =>
      Wishlist(
        id: 1,
        createdAt: fakeCreatedAt,
        name: 'Crémaillère',
        idOwner: owner,
        color: fakeColorBlue,
        canOwnerSeeTakenWish: canOwnerSeeTakenWish,
        visibility: WishlistVisibility.public,
        order: 0,
        updatedBy: owner,
        updatedAt: fakeUpdatedAt,
        collaborators: [
          if (collaboratorStatus != null)
            WishlistCollaborator(
              id: 'row-1',
              wishlistId: 1,
              userId: collaborator,
              status: collaboratorStatus,
              createdAt: fakeCreatedAt,
            ),
        ],
      );

  Future<void> pumpCard(WidgetTester tester, Wishlist wishlist) =>
      tester.pumpApp(
        SizedBox(
          width: 200,
          height: 200,
          child: WishlistCard(wishlist: wishlist, color: Colors.blue),
        ),
        overrides: [supabaseClientOverride(userId: fakeCurrentUserId)],
      );

  testWidgets('marks a collaborative wishlist', (tester) async {
    await pumpCard(
      tester,
      wishlist(collaboratorStatus: WishlistInvitationStatus.accepted),
    );

    expect(find.byIcon(Icons.people_alt), findsOneWidget);
  });

  testWidgets('not while the invitations are pending', (tester) async {
    await pumpCard(
      tester,
      wishlist(collaboratorStatus: WishlistInvitationStatus.pending),
    );

    expect(find.byIcon(Icons.people_alt), findsNothing);
  });

  testWidgets(
      'does not tell a collaborator that the bookings are hidden from the '
      'members: they are one', (tester) async {
    await pumpCard(
      tester,
      wishlist(
        owner: 'romain',
        collaborator: fakeCurrentUserId,
        collaboratorStatus: WishlistInvitationStatus.accepted,
        canOwnerSeeTakenWish: false,
      ),
    );

    expect(find.byIcon(Icons.visibility_off), findsNothing);
    expect(find.byIcon(Icons.people_alt), findsOneWidget);
  });

  testWidgets('tells a visitor that the bookings are hidden from the members',
      (tester) async {
    await pumpCard(
      tester,
      wishlist(owner: 'romain', canOwnerSeeTakenWish: false),
    );

    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
  });
}
