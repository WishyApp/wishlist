import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/widgets/avatar/stacked_avatars.dart';
import 'package:wishlist/shared/widgets/share_icon_button.dart';

class WishlistAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WishlistAppBar({
    super.key,
    required this.title,
    required this.wishlistTheme,
    required this.isMyWishlist,
    required this.canShareWishlist,
    required this.shareParams,
    required this.onShareError,
    required this.onSettings,
    this.memberAvatarUrls = const [],
  });

  static const double _borderRadius = 32;
  static const double _preferredHeight = 70;

  final String title;
  final ThemeData wishlistTheme;
  final bool isMyWishlist;
  final bool canShareWishlist;

  final ShareParams Function() shareParams;
  final ValueChanged<Object> onShareError;
  final VoidCallback onSettings;

  /// Avatars of the members of a collaborative wishlist (owner first), shown
  /// in the bar. Empty for a wishlist without collaborators.
  final List<String?> memberAvatarUrls;

  @override
  Size get preferredSize => const Size.fromHeight(_preferredHeight);

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: preferredSize,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(_borderRadius),
        ),
        child: AppWavePattern(
          backgroundColor: wishlistTheme.primaryColor,
          preset: WavePreset.appBar,
          rotationType: WaveRotationType.fixed,
          rotationAngle: 45,
          child: AppBar(
            backgroundColor: Colors.transparent,
            actions: [
              if (memberAvatarUrls.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Semantics(
                    label: context.l10n.collaborativeWishlistLabel,
                    child: ExcludeSemantics(
                      child: StackedAvatars(
                        avatarUrls: memberAvatarUrls,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              if (canShareWishlist)
                Padding(
                  padding: EdgeInsets.only(
                    right: isMyWishlist ? 0 : 8,
                  ),
                  child: ShareIconButton(
                    params: shareParams,
                    onError: onShareError,
                  ),
                ),
              if (isMyWishlist)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    icon: const Icon(Icons.settings, size: 32),
                    onPressed: onSettings,
                  ),
                ),
            ],
            foregroundColor: AppColors.background,
            title: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(title, style: AppTextStyles.titleSmall),
            ),
            centerTitle: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(_borderRadius),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
