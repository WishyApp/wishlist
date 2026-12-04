import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';

import '../../../fixtures/fake_data.dart';

WishlistCollaborator _collaborator(
  String userId,
  WishlistInvitationStatus status,
) =>
    WishlistCollaborator(
      id: 'row-$userId',
      wishlistId: 1,
      userId: userId,
      status: status,
      createdAt: DateTime(2026, 11, 2),
    );

/// [wishlist] with [collaborators], through its JSON like the repository
/// builds it (the collaborators are read only, copyWith keeps them).
Wishlist _withCollaborators(
  Wishlist wishlist,
  List<WishlistCollaborator> collaborators, {
  int? viewerOrder,
}) =>
    Wishlist.fromJson({
      ...wishlist.toJson(),
      'collaborators': [
        for (final c in collaborators) {...c.toJson()},
      ],
      'viewer_order': viewerOrder,
    });

void main() {
  group('Wishlist.hidesBookingsFrom', () {
    final hidden = fakeWishlist1.copyWith(canOwnerSeeTakenWish: false);
    final visible = fakeWishlist1.copyWith(canOwnerSeeTakenWish: true);

    test('hides the bookings from the owner when they are not shown', () {
      expect(hidden.hidesBookingsFrom(hidden.idOwner), isTrue);
    });

    test('does not hide them from the owner when they are shown', () {
      expect(visible.hidesBookingsFrom(visible.idOwner), isFalse);
    });

    test('does not hide them from another user', () {
      expect(hidden.hidesBookingsFrom('someone-else'), isFalse);
    });

    test('does not hide them without a session', () {
      expect(hidden.hidesBookingsFrom(null), isFalse);
    });

    test('hides them from the collaborators, invitees included', () {
      final shared = _withCollaborators(hidden, [
        _collaborator('julie', WishlistInvitationStatus.accepted),
        _collaborator('paul', WishlistInvitationStatus.pending),
      ]);

      expect(shared.hidesBookingsFrom('julie'), isTrue);
      expect(shared.hidesBookingsFrom('paul'), isTrue);
      expect(shared.hidesBookingsFrom('someone-else'), isFalse);
    });

    test('shows them to the collaborators when the owner shows them', () {
      final shared = _withCollaborators(visible, [
        _collaborator('julie', WishlistInvitationStatus.accepted),
      ]);

      expect(shared.hidesBookingsFrom('julie'), isFalse);
    });

    test('hides them from an invitee, who reads none whatever the setting', () {
      final shared = _withCollaborators(visible, [
        _collaborator('paul', WishlistInvitationStatus.pending),
      ]);

      expect(shared.hidesBookingsFrom('paul'), isTrue);
    });
  });

  group('Wishlist collaborators', () {
    final shared = _withCollaborators(fakeWishlist1, [
      _collaborator('julie', WishlistInvitationStatus.accepted),
      _collaborator('paul', WishlistInvitationStatus.pending),
    ]);

    test('the owner and the accepted collaborators are members', () {
      expect(shared.isMember(shared.idOwner), isTrue);
      expect(shared.isMember('julie'), isTrue);
      expect(shared.isMember('paul'), isFalse);
      expect(shared.isMember('someone-else'), isFalse);
      expect(shared.isMember(null), isFalse);
    });

    test('only the owner owns it', () {
      expect(shared.isOwnedBy(shared.idOwner), isTrue);
      expect(shared.isOwnedBy('julie'), isFalse);
      expect(shared.isOwnedBy(null), isFalse);
    });

    test('is collaborative with an accepted collaborator only', () {
      expect(shared.isCollaborative, isTrue);
      expect(shared.acceptedCollaborators.map((c) => c.userId), ['julie']);

      final invitedOnly = _withCollaborators(fakeWishlist1, [
        _collaborator('paul', WishlistInvitationStatus.pending),
      ]);
      expect(invitedOnly.isCollaborative, isFalse);
      expect(fakeWishlist1.isCollaborative, isFalse);
    });

    test('copyWith keeps the collaborators and the viewer order', () {
      final viewed = _withCollaborators(
        fakeWishlist1,
        [_collaborator('julie', WishlistInvitationStatus.accepted)],
        viewerOrder: 4,
      );
      final renamed = viewed.copyWith(name: 'Crémaillère');

      expect(renamed.collaborators, viewed.collaborators);
      expect(renamed.viewerOrder, 4);
    });

    test('the collaborators and the viewer order are never sent', () {
      final viewed = _withCollaborators(
        fakeWishlist1,
        [_collaborator('julie', WishlistInvitationStatus.accepted)],
        viewerOrder: 4,
      );

      expect(viewed.toJson().keys, isNot(contains('collaborators')));
      expect(viewed.toJson().keys, isNot(contains('viewer_order')));
    });

    test('is placed by the viewer order when there is one', () {
      expect(fakeWishlist1.displayOrder, fakeWishlist1.order);
      expect(
        _withCollaborators(fakeWishlist1, const [], viewerOrder: 7)
            .displayOrder,
        7,
      );
    });
  });
}
