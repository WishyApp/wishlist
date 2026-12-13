import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/models/booked_wish_sort_type.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/utils/booked_wish_sort_utils.dart';

import '../../fixtures/fake_data.dart';

void main() {
  const alphabetical = BookedWishSort(
    type: BookedWishSortType.alphabetical,
    order: SortOrder.ascending,
  );
  // Alice (friend 1) shows as "Zoé" to the current user, Bob (friend 2) has
  // no name for friends.
  String ownerName(BookedWishWithDetails bookedWish) =>
      bookedWish.ownerId == fakeFriendUserId1 ? 'Zoé' : bookedWish.ownerPseudo;

  final wishes = [fakeBookedWish1, fakeBookedWish2];

  group('filterAndGroupWishes', () {
    test('sorts the owners by pseudo by default', () {
      final grouped =
          BookedWishSortUtils.filterAndGroupWishes(wishes, sort: alphabetical);

      expect(grouped.keys, [fakeFriendUserId1, fakeFriendUserId2]);
    });

    test('sorts the owners by the name shown', () {
      final grouped = BookedWishSortUtils.filterAndGroupWishes(
        wishes,
        sort: alphabetical,
        ownerName: ownerName,
      );

      // Bob before Zoé
      expect(grouped.keys, [fakeFriendUserId2, fakeFriendUserId1]);
    });

    test('finds an owner by the name shown and by the pseudo', () {
      for (final query in ['zoe', 'alic']) {
        final grouped = BookedWishSortUtils.filterAndGroupWishes(
          wishes,
          sort: alphabetical,
          searchQuery: query,
          ownerName: ownerName,
        );

        expect(grouped.keys, [fakeFriendUserId1], reason: query);
      }
    });
  });
}
