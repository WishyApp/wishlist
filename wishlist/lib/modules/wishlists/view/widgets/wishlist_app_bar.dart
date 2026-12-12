import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/wishlist_background.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';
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
    this.snowSession,
    required this.onSettings,
    this.onShowMembers,
  });

  static const double _borderRadius = 32;
  static const double _preferredHeight = 70;

  final String title;
  final ThemeData wishlistTheme;
  final bool isMyWishlist;
  final bool canShareWishlist;

  final ShareParams Function() shareParams;
  final ValueChanged<Object> onShareError;

  /// Ouverture de l'écran : la neige de Noël ne rejoue pas si l'app bar est
  /// recréée pendant un rechargement
  final SnowSession? snowSession;
  final VoidCallback onSettings;

  /// Shows the members of a collaborative wishlist, to a reader who is not
  /// one of them. Null: no button (a wishlist without collaborators, or a
  /// member, who knows them).
  final VoidCallback? onShowMembers;

  @override
  Size get preferredSize => const Size.fromHeight(_preferredHeight);

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: preferredSize,
      child: WishlistBackground(
        // A new session (another wishlist in the same screen State) remounts
        // the background, whose initState is where it decides to snow
        key: ObjectKey(snowSession),
        backgroundColor: wishlistTheme.primaryColor,
        preset: WavePreset.appBar,
        rotationType: WaveRotationType.fixed,
        rotationAngle: 45,
        snowOnOpen: true,
        snowSession: snowSession,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(_borderRadius),
        ),
        child: AppBar(
          leading: AppBackButton.implied(context),
          backgroundColor: Colors.transparent,
          actions: [
            if (onShowMembers != null)
              IconButton(
                // No tooltip: the label is only for screen readers
                icon: Icon(
                  Icons.people_alt,
                  size: 28,
                  semanticLabel: context.l10n.wishlistMembers,
                ),
                onPressed: onShowMembers,
              ),
            if (canShareWishlist)
              Padding(
                padding: EdgeInsets.only(right: isMyWishlist ? 0 : 8),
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
    );
  }
}
