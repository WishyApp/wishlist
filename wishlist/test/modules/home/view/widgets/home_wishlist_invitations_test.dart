import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/home/view/widgets/home_wishlist_invitations.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/fake_providers.dart';
import '../../../../pump_app.dart';

class _MockRepository extends Mock implements WishlistCollaboratorRepository {}

void main() {
  final l10n = AppLocalizationsFr();
  late _MockRepository repository;

  final invitation = WishlistInvitation(
    id: 'row-1',
    wishlistId: 3,
    wishlistName: 'Crémaillère',
    wishlistColor: '#FFAA00',
    ownerId: 'romain',
    ownerPseudo: 'Romain',
    createdAt: DateTime(2026, 11, 29),
  );

  setUp(() {
    repository = _MockRepository();
    when(
      () => repository.respondToInvitation(
        wishlistId: any(named: 'wishlistId'),
        accept: any(named: 'accept'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    IList<WishlistInvitation> invitations,
  ) async {
    await tester.pumpApp(
      const SingleChildScrollView(child: HomeWishlistInvitations()),
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        pendingWishlistInvitationsProvider
            .overrideWith((ref) => Stream.value(invitations)),
        wishlistCollaboratorRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows nothing without invitation', (tester) async {
    await pump(tester, const IListConst([]));

    expect(find.text(l10n.wishlistInvitationsTitle), findsNothing);
  });

  testWidgets('shows who invites to which wishlist', (tester) async {
    await pump(tester, [invitation].lock);

    expect(find.text(l10n.wishlistInvitationsTitle), findsOneWidget);
    expect(
      find.text(l10n.wishlistInvitationMessage('Romain', 'Crémaillère')),
      findsOneWidget,
    );
  });

  for (final accept in [true, false]) {
    testWidgets(accept ? 'joins the wishlist' : 'declines the invitation',
        (tester) async {
      await pump(tester, [invitation].lock);

      await tester.tap(
        find
            .text(accept ? l10n.acceptInvitation : l10n.declineInvitation)
            .first,
      );
      await tester.pump();

      verify(
        () => repository.respondToInvitation(wishlistId: 3, accept: accept),
      ).called(1);
      // Lets the success snackbar go away. The card keeps waiting until the
      // invitations stream drops it (the buttons spin, pumpAndSettle would
      // not end)
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
