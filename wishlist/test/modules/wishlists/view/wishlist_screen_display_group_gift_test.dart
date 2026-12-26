import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/modules/wishlists/view/wishlist_screen_display_provider.dart';
import 'package:wishlist/modules/wishlists/view/wishlist_screen_notifier.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';

void main() {
  Wish groupGift(int id, double? contributed) => fakeWish1
      .copyWith(
        price: const Optional.value(100),
        fundingMode: WishFundingMode.groupGift,
        groupGiftProgress: Optional.value(
          GroupGiftProgress(
            contributed: contributed,
            contributors: contributed == null ? null : 2,
          ),
        ),
      )
      .withId(id);

  Future<WishlistScreenDisplay> display(List<Wish> wishes) async {
    final container = ProviderContainer(
      retry: noRetry,
      overrides: wishlistScreenOverrides(
        wishlistId: 2,
        wishlist: fakeWishlist2,
        wishes: wishes,
        completedWishes: [],
        currentUserId: fakeFriendUserId2,
      ),
    );
    addTearDown(container.dispose);
    container
      ..listen(wishlistScreenDisplayProvider(2), (_, __) {})
      ..listen(wishlistScreenProvider(2), (_, __) {});
    await pumpEventQueue();
    return container.read(wishlistScreenDisplayProvider(2));
  }

  test('a group gift is pending until complete, then booked', () async {
    final result = await display([
      groupGift(201, 40),
      groupGift(202, 100),
      // Hidden progress: pending, like a hidden booking
      groupGift(203, null),
    ]);

    expect(result.pending.map((w) => w.id), unorderedEquals([201, 203]));
    expect(result.booked.map((w) => w.id), [202]);
    expect(result.bookedQuantityOverrides[202], 1);
    expect(result.pendingQuantityOverrides[201], 1);
  });
}

extension on Wish {
  /// The same wish under another id (copyWith keeps the id).
  Wish withId(int id) => Wish.fromJson({...toJson(), 'id': id}).copyWith(
        groupGiftProgress: Optional.value(groupGiftProgress),
      );
}
