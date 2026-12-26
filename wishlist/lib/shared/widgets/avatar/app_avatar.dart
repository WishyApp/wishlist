import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/infra/avatar_service.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/widgets/app_cached_network_image.dart';

class AppAvatar extends ConsumerWidget {
  const AppAvatar({
    super.key,
    this.avatarUrl,
    required this.size,
    bool this.hasBorders = true,
  });

  /// A photo without a frame; the default avatar keeps its circle. The
  /// borderless default avatar only suits the [AppColors.background].
  const AppAvatar.unframedPhoto({
    super.key,
    this.avatarUrl,
    required this.size,
  }) : hasBorders = null;

  final String? avatarUrl;
  final double size;

  /// Null: framed only when there is no photo (see [AppAvatar.unframedPhoto]).
  final bool? hasBorders;

  static const Color _iconColor = AppColors.background;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullAvatarUrl =
        ref.watch(avatarServiceProvider).getAvatarUrl(avatarUrl);
    final hasBorders = this.hasBorders ?? fullAvatarUrl.isEmpty;

    if (fullAvatarUrl.isNotEmpty) {
      final Widget avatarImage = ClipOval(
        child: AppCachedNetworkImage.loaded(
          src: fullAvatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );

      if (hasBorders) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.makara,
              width: 4,
            ),
          ),
          child: avatarImage,
        );
      } else {
        return avatarImage;
      }
    }
    return _defaultIcon(hasBorders: hasBorders);
  }

  Widget _defaultIcon({required bool hasBorders}) {
    if (hasBorders) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.makara,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            Icons.account_circle,
            color: _iconColor,
            size: size,
          ),
        ),
      );
    }
    // Affiche l'icône account_circle et masque le cercle externe
    // avec une bordure circulaire
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.scale(
          scale: 1.2,
          child: Icon(
            Icons.account_circle,
            color: _iconColor,
            size: size,
          ),
        ),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.background,
              width: size * 0.1,
            ),
          ),
        ),
      ],
    );
  }
}
