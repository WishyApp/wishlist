import 'dart:math';

import 'package:intl/intl.dart';
import 'package:wishlist/shared/models/wish/wish.dart';

/// Whole percentage of the target of [wish] already pledged, null when the
/// progress is not visible. Rounded down, so that 100 % means reached.
int? groupGiftPercent(Wish wish) {
  final ratio = wish.groupGiftRatio;
  if (ratio == null) {
    return null;
  }
  return wish.isGroupGiftComplete ? 100 : min(99, (ratio * 100).floor());
}

/// [percent] as the locale writes a percentage ("68 %" in French).
String formatPercent(int percent, String locale) =>
    NumberFormat.percentPattern(locale).format(percent / 100);

/// Shares of the target offered as quick amounts in the pledge sheet.
const _quickAmountShares = [0.1, 0.2, 0.5];

/// Quick amounts for a pledge towards [target]: 10 %, 20 % and 50 % of it,
/// each rounded to the nearest 1, 2 or 5 × 10ⁿ, kept only if positive and
/// within [max] (what the user may still pledge, null when unknown). In
/// increasing order, without duplicates.
List<double> groupGiftQuickAmounts({
  required double target,
  required double? max,
}) {
  final amounts = <double>{
    for (final share in _quickAmountShares) roundToNiceAmount(target * share),
  };
  return amounts
      .where((amount) => amount > 0 && (max == null || amount <= max))
      .toList()
    ..sort();
}

/// [amount] rounded to the nearest 1, 2 or 5 × 10ⁿ (0 for 0 or less).
double roundToNiceAmount(double amount) {
  if (amount <= 0) {
    return 0;
  }
  final magnitude = pow(10, (log(amount) / ln10).floor()).toDouble();
  final candidates = [
    for (final step in const [1, 2, 5, 10]) step * magnitude,
  ];
  return candidates.reduce(
    (best, candidate) =>
        (candidate - amount).abs() < (best - amount).abs() ? candidate : best,
  );
}
