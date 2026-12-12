import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/favourite_button.dart';
import 'package:wishlist/shared/theme/widgets/wishlist_background.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';

/// AppBar personnalisé pour l'écran de formulaire de wish (création/édition)
class WishFormAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WishFormAppBar({
    super.key,
    required this.title,
    required this.backgroundColor,
    required this.isFavourite,
    required this.onFavouriteTap,
  });

  final String title;
  final Color backgroundColor;
  final bool isFavourite;
  final Future<bool> Function({required bool isLiked}) onFavouriteTap;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: preferredSize,
      child: WishlistBackground(
        backgroundColor: backgroundColor,
        preset: WavePreset.appBar,
        rotationType: WaveRotationType.fixed,
        rotationAngle: 45,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: AppBar(
          leading: AppBackButton.implied(context),
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.background,
          elevation: 0,
          title: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(title, style: AppTextStyles.titleSmall),
          ),
          centerTitle: true,
          actions: [
            FavouriteButton(isLiked: isFavourite, onTap: onFavouriteTap),
          ],
        ),
      ),
    );
  }
}
