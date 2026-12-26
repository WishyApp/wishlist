import 'package:freezed_annotation/freezed_annotation.dart';

part 'group_gift_progress.freezed.dart';

/// Progress of a group gift, as `get_group_gift_progress` returns it.
///
/// [contributed] and [contributors] are null when the caller may not see the
/// pledges: the owner who hides the bookings of the wishlist. [myAmount] is
/// the caller's own pledge, null when they did not pledge.
@freezed
abstract class GroupGiftProgress with _$GroupGiftProgress {
  const factory GroupGiftProgress({
    double? contributed,
    int? contributors,
    double? myAmount,
  }) = _GroupGiftProgress;

  const GroupGiftProgress._();

  /// One row of `get_group_gift_progress`. Postgres numerics may come as an
  /// int or a double.
  factory GroupGiftProgress.fromRow(Map<String, dynamic> row) {
    return GroupGiftProgress(
      contributed: (row['contributed'] as num?)?.toDouble(),
      contributors: (row['contributors'] as num?)?.toInt(),
      myAmount: (row['my_amount'] as num?)?.toDouble(),
    );
  }

  /// The caller may not see the total nor who pledged.
  bool get isHidden => contributed == null;
}
