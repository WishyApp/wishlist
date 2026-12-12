import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_box_shadow.dart';
import 'package:wishlist/shared/theme/colors.dart';

/// Round button at the top right of the wish screen, matching the back button
/// on the left: copies the wish into a wishlist of the user. Icon only,
/// [semanticLabel] is read by screen readers.
class CopyWishButton extends StatefulWidget {
  const CopyWishButton({
    super.key,
    required this.semanticLabel,
    required this.onPressed,
  });

  /// Its width with the tap target, for the elements of the same row.
  static const double footprint = 48;

  final String semanticLabel;

  /// The whole copy: taps are ignored until it completes, so a double tap
  /// does not open two dialogs.
  final Future<void> Function() onPressed;

  @override
  State<CopyWishButton> createState() => _CopyWishButtonState();
}

class _CopyWishButtonState extends State<CopyWishButton> {
  bool _isCopying = false;

  Future<void> _onPressed() async {
    if (_isCopying) {
      return;
    }
    _isCopying = true;
    try {
      await widget.onPressed();
    } finally {
      _isCopying = false;
    }
  }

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
        onPressed: _onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.darkGrey,
        ),
        icon: Icon(
          Icons.library_add_outlined,
          size: 26,
          semanticLabel: widget.semanticLabel,
        ),
      ),
    );
  }
}
