import 'package:flutter/material.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_box_shadow.dart';
import 'package:wishlist/shared/theme/colors.dart';

/// Round button at the top right of the wish screen, matching the back button
/// on the left: copies the wish into a wishlist of the user. Icon only,
/// [semanticLabel] is read by screen readers.
class CopyWishButton extends StatelessWidget {
  const CopyWishButton({
    super.key,
    required this.semanticLabel,
    required this.onPressed,
  });

  /// Its width with the tap target, for the elements of the same row.
  static const double footprint = 48;

  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [consultBoxShadow],
      ),
      child: IconButton.filled(
        // Same size as the back button (32 + 2 * 6)
        padding: const EdgeInsets.all(9),
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.darkGrey,
        ),
        icon: Icon(
          Icons.library_add_outlined,
          size: 26,
          semanticLabel: semanticLabel,
        ),
      ),
    );
  }
}
