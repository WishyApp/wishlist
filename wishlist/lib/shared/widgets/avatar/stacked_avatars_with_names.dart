import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/widgets/avatar/stacked_avatars.dart';

/// [StackedAvatars] whose names show in a tooltip on tap: one name, or a
/// bulleted list.
class StackedAvatarsWithNames extends StatelessWidget {
  const StackedAvatarsWithNames({
    super.key,
    required this.avatarUrls,
    required this.names,
    this.size = 32,
    this.borderColor = AppColors.background,
  });

  final List<String?> avatarUrls;

  /// In the order of [avatarUrls].
  final List<String> names;
  final double size;

  /// See [StackedAvatars.borderColor].
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    if (avatarUrls.isEmpty) {
      return const SizedBox.shrink();
    }
    return Tooltip(
      message: names.length == 1
          ? names.single
          : names.map((name) => '• $name').join('\n'),
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 2),
      waitDuration: Duration.zero,
      child: StackedAvatars(
        avatarUrls: avatarUrls,
        size: size,
        borderColor: borderColor,
      ),
    );
  }
}
