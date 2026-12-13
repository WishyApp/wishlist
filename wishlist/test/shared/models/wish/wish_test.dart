import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../../fixtures/fake_data.dart';

void main() {
  group('Wish.copyWith currency', () {
    final wish = fakeWish1.copyWith(currency: 'JPY');

    test('keeps the currency when it is not given', () {
      expect(wish.copyWith(name: 'x').currency, 'JPY');
    });

    test('replaces the currency when given', () {
      expect(wish.copyWith(currency: 'CHF').currency, 'CHF');
    });
  });

  group('Wish.pendingQuantity / bookableQuantity', () {
    final wish = fakeWish1.copyWith(quantity: 3);
    final bookedOne = wish.copyWith(
      takenByUser: [fakeWishTakenByUser.copyWith(wishId: wish.id)].toIList(),
    );

    test('equals the quantity when nothing is booked nor received', () {
      expect(wish.bookableQuantity(), 3);
      expect(wish.pendingQuantity(), 3);
    });

    test('received alone is subtracted', () {
      expect(wish.bookableQuantity(receivedQuantity: 1), 2);
    });

    test('is 0 for a fully received wish', () {
      expect(wish.bookableQuantity(receivedQuantity: 3), 0);
    });

    test('received consumes the bookings: booked 1, received 1 leaves 2', () {
      expect(bookedOne.bookableQuantity(receivedQuantity: 1), 2);
      expect(bookedOne.pendingQuantity(receivedQuantity: 1), 2);
    });

    test('booked above received: booked 1, received 0 leaves 2', () {
      expect(bookedOne.pendingQuantity(), 2);
    });

    test('received above booked: booked 1, received 2 leaves 1', () {
      expect(bookedOne.pendingQuantity(receivedQuantity: 2), 1);
    });

    test('ignoreBookings only subtracts the received quantity', () {
      final bookedTwo = wish.copyWith(
        takenByUser: [
          fakeWishTakenByUser.copyWith(wishId: wish.id, quantity: 2),
        ].toIList(),
      );

      expect(bookedOne.pendingQuantity(ignoreBookings: true), 3);
      expect(
        bookedTwo.pendingQuantity(receivedQuantity: 1, ignoreBookings: true),
        2,
      );
      expect(
        bookedTwo.pendingQuantity(receivedQuantity: 5, ignoreBookings: true),
        0,
      );
    });

    test('never goes below 0', () {
      expect(fakeWishBooked.bookableQuantity(receivedQuantity: 1), 0);
      expect(wish.bookableQuantity(receivedQuantity: 5), 0);
    });
  });

  group('Wish.remainingBookedQuantity', () {
    final wish = fakeWish1.copyWith(
      quantity: 5,
      takenByUser: [
        fakeWishTakenByUser.copyWith(wishId: fakeWish1.id, quantity: 3),
      ].toIList(),
    );

    test('equals the booked quantity when nothing is received', () {
      expect(wish.remainingBookedQuantity(), 3);
    });

    test('received consumes the bookings: booked 3, received 1 leaves 2', () {
      expect(wish.remainingBookedQuantity(receivedQuantity: 1), 2);
    });

    test('is 0 once the bookings are all received', () {
      expect(wish.remainingBookedQuantity(receivedQuantity: 3), 0);
    });

    test('never goes below 0', () {
      expect(wish.remainingBookedQuantity(receivedQuantity: 5), 0);
    });

    test('is 0 for a wish nobody booked', () {
      expect(fakeWish1.remainingBookedQuantity(receivedQuantity: 1), 0);
    });
  });

  group('group gift', () {
    final groupGift = fakeWish1.copyWith(
      price: const Optional.value(1250),
      fundingMode: WishFundingMode.groupGift,
    );
    Wish withContributed(double? contributed, {Wish? wish}) =>
        (wish ?? groupGift).copyWith(
          groupGiftProgress: Optional.value(
            GroupGiftProgress(
              contributed: contributed,
              contributors: contributed == null ? null : 3,
            ),
          ),
        );

    test('a booking wish is not a group gift and has no progress', () {
      final wish = withContributed(500, wish: fakeWish1);

      expect(wish.isGroupGift, isFalse);
      expect(wish.groupGiftRatio, isNull);
      expect(wish.groupGiftRemaining, isNull);
      expect(wish.isGroupGiftComplete, isFalse);
    });

    test('ratio and remaining from the pledged total', () {
      expect(withContributed(0).groupGiftRatio, 0);
      expect(withContributed(0).groupGiftRemaining, 1250);
      expect(withContributed(850).groupGiftRatio, closeTo(0.68, 1e-9));
      expect(withContributed(850).groupGiftRemaining, 400);
      expect(withContributed(850).isGroupGiftComplete, isFalse);
    });

    test('is complete once the total reaches the price', () {
      final complete = withContributed(1250);

      expect(complete.groupGiftRatio, 1);
      expect(complete.groupGiftRemaining, 0);
      expect(complete.isGroupGiftComplete, isTrue);
    });

    test('stays at 100 % when the price drops below the total', () {
      final wish =
          withContributed(1250).copyWith(price: const Optional.value(1000));

      expect(wish.groupGiftRatio, 1);
      expect(wish.groupGiftRemaining, 0);
      expect(wish.isGroupGiftComplete, isTrue);
    });

    test('rounding below the amount precision counts as reached', () {
      final wish = withContributed(33.33 + 33.33 + 33.34 - 1e-6)
          .copyWith(price: const Optional.value(100));

      expect(wish.isGroupGiftComplete, isTrue);
    });

    test('hidden progress: no ratio, no remaining, not complete', () {
      final hidden = withContributed(null);

      expect(hidden.groupGiftProgress!.isHidden, isTrue);
      expect(hidden.groupGiftRatio, isNull);
      expect(hidden.groupGiftRemaining, isNull);
      expect(hidden.isGroupGiftComplete, isFalse);
      // Not loaded yet: same as hidden
      expect(groupGift.groupGiftRatio, isNull);
    });

    test('is never bookable', () {
      expect(groupGift.availableQuantity, 0);
      expect(groupGift.bookableQuantity(), 0);
      expect(groupGift.isFullyBooked, isTrue);
      expect(groupGift.pendingQuantity(), 1);
    });

    test('pending until complete, then booked', () {
      expect(withContributed(850).pendingQuantity(), 1);
      expect(withContributed(850).remainingBookedQuantity(), 0);
      expect(withContributed(1250).pendingQuantity(), 0);
      expect(withContributed(1250).remainingBookedQuantity(), 1);
      // Received: neither pending nor booked
      final complete = withContributed(1250);
      expect(complete.remainingBookedQuantity(receivedQuantity: 1), 0);
      expect(withContributed(850).pendingQuantity(receivedQuantity: 1), 0);
    });

    test('hidden progress stays pending', () {
      expect(withContributed(null).pendingQuantity(), 1);
      expect(withContributed(null).remainingBookedQuantity(), 0);
      expect(
        withContributed(1250).pendingQuantity(ignoreBookings: true),
        1,
      );
    });

    test('copyWith clears the pot link and the progress', () {
      final wish = withContributed(10).copyWith(
        potUrl: const Optional.value('https://pot.example/abc'),
      );

      expect(wish.potUrl, 'https://pot.example/abc');
      expect(wish.copyWith(name: 'x').potUrl, 'https://pot.example/abc');
      expect(
        wish.copyWith(potUrl: const Optional.value(null)).potUrl,
        isNull,
      );
      expect(
        wish
            .copyWith(groupGiftProgress: const Optional.value(null))
            .groupGiftProgress,
        isNull,
      );
    });

    test('JSON round trip of funding_mode and pot_url', () {
      final json = groupGift
          .copyWith(potUrl: const Optional.value('https://pot.example/abc'))
          .toJson();

      expect(json['funding_mode'], 'group_gift');
      expect(json['pot_url'], 'https://pot.example/abc');
      expect(json.containsKey('contributions'), isFalse);

      final parsed = Wish.fromJson(json);
      expect(parsed.fundingMode, WishFundingMode.groupGift);
      expect(parsed.potUrl, 'https://pot.example/abc');
    });

    test('reads booking when funding_mode is missing or unknown', () {
      final json = fakeWish1.toJson()..remove('funding_mode');

      expect(Wish.fromJson(json).fundingMode, WishFundingMode.booking);
      expect(
        Wish.fromJson({...json, 'funding_mode': 'raffle'}).fundingMode,
        WishFundingMode.booking,
      );
    });

    test('reads the embedded contributions', () {
      final wish = Wish.fromJson({
        ...groupGift.toJson(),
        'contributions': [
          {
            'id': '7b5e7a2c-0000-4000-8000-000000000001',
            'user_id': fakeFriendUserId1,
            'created_at': '2026-12-01T10:00:00Z',
            'user_pseudo': 'Alice',
          },
        ],
      });

      expect(wish.contributions, hasLength(1));
      expect(wish.contributions.first.userId, fakeFriendUserId1);
      expect(wish.contributions.first.userPseudo, 'Alice');
    });
  });

  group('GroupGiftProgress.fromRow', () {
    test('reads numerics given as int or double', () {
      final progress = GroupGiftProgress.fromRow({
        'wish_id': 1,
        'contributed': 850,
        'contributors': 3,
        'my_amount': 40.5,
      });

      expect(progress.contributed, 850.0);
      expect(progress.contributors, 3);
      expect(progress.myAmount, 40.5);
      expect(progress.isHidden, isFalse);
    });

    test('hidden totals read as null', () {
      final progress = GroupGiftProgress.fromRow({
        'wish_id': 1,
        'contributed': null,
        'contributors': null,
        'my_amount': null,
      });

      expect(progress.isHidden, isTrue);
      expect(progress.myAmount, isNull);
    });
  });
}
