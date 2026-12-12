import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';

class SettingsLine extends StatelessWidget {
  const SettingsLine({
    super.key,
    required this.title,
    this.onTap,
    this.value,
    this.description,
    this.trailing,
  });

  final String title;

  /// Current value of the setting, shown before the arrow.
  final String? value;

  /// Explanation under the title.
  final String? description;

  /// Shown at the end of the line in place of the arrow, e.g. a switch.
  final Widget? trailing;

  /// Null for an information line: no ripple, no arrow.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final description = this.description;
    final trailing = this.trailing;
    final onTap = this.onTap;

    final titleText = Text(
      title,
      style: AppTextStyles.smaller,
    );

    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (description == null)
            titleText
          else
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  titleText,
                  Text(
                    description,
                    style: AppTextStyles.tiny.copyWith(color: AppColors.makara),
                  ),
                ],
              ),
            ),
          if (value != null) ...[
            const SizedBox(width: 16),
            // A long value ellipsizes (large text scale) instead of
            // overflowing
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.smaller.copyWith(color: Colors.grey),
              ),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing,
          ] else if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, size: 18),
          ],
        ],
      ),
    );

    final line = Material(
      color: AppColors.gainsboro,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );

    // The title and the switch are read as one control
    return trailing == null ? line : MergeSemantics(child: line);
  }
}
