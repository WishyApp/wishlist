import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/group_gift_format.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../fixtures/fake_data.dart';

void main() {
  group('roundToNiceAmount', () {
    test('rounds to the nearest 1, 2 or 5 × 10ⁿ', () {
      expect(roundToNiceAmount(125), 100);
      expect(roundToNiceAmount(250), 200);
      expect(roundToNiceAmount(625), 500);
      expect(roundToNiceAmount(8), 10);
      expect(roundToNiceAmount(3.2), 2);
      expect(roundToNiceAmount(0.4), 0.5);
      expect(roundToNiceAmount(0), 0);
    });
  });

  group('groupGiftQuickAmounts', () {
    test('10, 20 and 50 % of the target, rounded', () {
      expect(groupGiftQuickAmounts(target: 1250, max: 1250), [100, 200, 500]);
    });

    test('only the amounts within what is left', () {
      expect(groupGiftQuickAmounts(target: 1250, max: 400), [100, 200]);
      expect(groupGiftQuickAmounts(target: 1250, max: 50), isEmpty);
    });

    test('no duplicates for a small target', () {
      expect(groupGiftQuickAmounts(target: 10, max: null), [1, 2, 5]);
      expect(groupGiftQuickAmounts(target: 4, max: null), [0.5, 1, 2]);
    });
  });

  group('groupGiftPercent', () {
    Wish withContributed(double? contributed) => fakeWish1.copyWith(
          price: const Optional.value(1000),
          fundingMode: WishFundingMode.groupGift,
          groupGiftProgress: Optional.value(
            GroupGiftProgress(contributed: contributed),
          ),
        );

    test('rounds down so that only a complete gift shows 100 %', () {
      expect(groupGiftPercent(withContributed(680)), 68);
      expect(groupGiftPercent(withContributed(999.9)), 99);
      expect(groupGiftPercent(withContributed(1000)), 100);
      expect(groupGiftPercent(withContributed(null)), isNull);
    });

    test('formats like the locale', () {
      expect(formatPercent(68, 'fr'), '68 %');
      expect(formatPercent(68, 'en'), '68%');
    });
  });
}
