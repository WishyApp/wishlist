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
