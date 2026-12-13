import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_card.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/providers/wishlist_theme_provider.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/pill.dart';
import 'package:wishlist/shared/utils/formatters.dart';
import 'package:wishlist/shared/widgets/avatar/stacked_avatars.dart';
import 'package:wishlist/shared/widgets/optimistic_favourite.dart';
import 'package:wishlist/shared/widgets/wish_image.dart';

class WishCard extends ConsumerWidget {
  const WishCard({
    super.key,
    required this.wish,
    required this.onTap,
    this.onFavouriteChanged,
    required this.isMyWishlist,
    required this.cardType,
    this.subtitle,
    this.quantityOverride,
    this.onLongPress,
    this.isSelected = false,
    this.showAvatars = true,
    this.showReceivedBadge = false,
    this.showReceiptRequestBadge = false,
  });

  static const double _cardPadding = 12;
  static const double _selectionBorderWidth = 3;

  final Wish wish;
  final void Function() onTap;

  /// Lets the owner toggle the favourite from the heart. Without it the
  /// heart is a plain indicator.
  final FavouriteChanged? onFavouriteChanged;
  final bool isMyWishlist;
  final WishlistStatsCardType cardType;
  final String? subtitle;
  final int? quantityOverride;
  final VoidCallback? onLongPress;
  final bool isSelected;
  final bool showAvatars;

  /// Marks the wish as received by its owner
  final bool showReceivedBadge;

  /// Tells the owner that someone asks whether they received the wish
  final bool showReceiptRequestBadge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistThemeAsync =
        ref.watch(wishlistThemeProvider(wish.wishlistId));

    return wishlistThemeAsync.when(
      data: (wishlistTheme) => _buildCard(context, wishlistTheme.primaryColor),
      loading: () => _buildCard(context, AppColors.primary),
      error: (_, __) => _buildCard(context, AppColors.primary),
    );
  }

  Widget _buildCard(BuildContext context, Color primaryColor) {
    final price = wish.price;
    final subtitle = this.subtitle;
    final hasSubtitle = subtitle != null && subtitle.isNotEmpty;
    final hasPrice = price != null;
    final shouldDisplayFavouriteIcon =
        isMyWishlist || (!isMyWishlist && wish.isFavourite);
    final shouldDisplayAvatars = showAvatars &&
        cardType == WishlistStatsCardType.booked &&
        wish.takenByUser.isNotEmpty;

    final borderRadius = BorderRadius.circular(24);

    // Calculer la quantité à afficher selon le contexte
    final quantityToDisplay = quantityOverride ?? _getQuantityToDisplay();

    final cardPadding =
        isSelected ? _cardPadding - _selectionBorderWidth : _cardPadding;

    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          children: [
            Ink(
              padding: EdgeInsets.all(cardPadding),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(24),
                border: isSelected
                    ? Border.all(
                        color: primaryColor,
                        width: _selectionBorderWidth,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  _WishImageWithQuantity(
                    iconUrl: wish.iconUrl,
                    quantityToDisplay: quantityToDisplay,
                    primaryColor: primaryColor,
                    showReceivedBadge: showReceivedBadge,
                    showReceiptRequestBadge: showReceiptRequestBadge,
                  ),
                  const Gap(16),
                  Expanded(
                    child: _WishCardContent(
                      wish: wish,
                      subtitle: subtitle,
                      price: price,
                      hasSubtitle: hasSubtitle,
                      hasPrice: hasPrice,
                      shouldDisplayFavouriteIcon: shouldDisplayFavouriteIcon,
                      shouldDisplayAvatars: shouldDisplayAvatars,
                    ),
                  ),
                ],
              ),
            ),
            if (shouldDisplayAvatars)
              Positioned(
                left: cardPadding + 80,
                top: cardPadding + 36,
                child: _WishReserversAvatars(
                  wish: wish,
                ),
              ),
            if (isSelected)
              Positioned(
                top: 8,
                left: 8,
                child: _SelectionCheckIcon(color: primaryColor),
              ),
            if (shouldDisplayFavouriteIcon)
              Positioned(
                top: 4,
                right: 4,
                child: _FavoriteIconButton(
                  // The list reorders on a favourite change: the optimistic
                  // value must stay with its wish.
                  key: ValueKey(wish.id),
                  isFavourite: wish.isFavourite,
                  onChanged: isMyWishlist ? onFavouriteChanged : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  int _getQuantityToDisplay() {
    switch (cardType) {
      case WishlistStatsCardType.pending:
        return wish.availableQuantity;
      case WishlistStatsCardType.booked:
        return wish.totalBookedQuantity;
    }
  }
}

/// Widget affichant l'image du wish avec la quantité en badge
class _WishImageWithQuantity extends StatelessWidget {
  const _WishImageWithQuantity({
    required this.iconUrl,
    required this.quantityToDisplay,
    required this.primaryColor,
    required this.showReceivedBadge,
    required this.showReceiptRequestBadge,
  });

  final String? iconUrl;
  final int quantityToDisplay;
  final Color primaryColor;
  final bool showReceivedBadge;
  final bool showReceiptRequestBadge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        WishImage(
          iconUrl: iconUrl,
        ),
        if (showReceivedBadge)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 2),
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 14),
            ),
          )
        else if (showReceiptRequestBadge)
          Positioned(
            top: -4,
            right: -4,
            child: Tooltip(
              message: context.l10n.wishReceiptRequestBadge,
              child: Semantics(
                label: context.l10n.wishReceiptRequestBadge,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                  child: const Icon(
                    Icons.question_mark,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ),
          ),
        if (quantityToDisplay > 1)
          Positioned(
            bottom: -4,
            right: -4,
            child: Pill(
              text: 'x$quantityToDisplay',
              backgroundColor: primaryColor,
              textStyle: AppTextStyles.smaller,
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
            ),
          ),
      ],
    );
  }
}

/// Widget affichant le contenu textuel de la carte (titre, subtitle, prix)
class _WishCardContent extends StatelessWidget {
  const _WishCardContent({
    required this.wish,
    required this.subtitle,
    required this.price,
    required this.hasSubtitle,
    required this.hasPrice,
    required this.shouldDisplayFavouriteIcon,
    required this.shouldDisplayAvatars,
  });

  final Wish wish;
  final String? subtitle;
  final double? price;
  final bool hasSubtitle;
  final bool hasPrice;
  final bool shouldDisplayFavouriteIcon;
  final bool shouldDisplayAvatars;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _WishTitle(
          name: wish.name,
          shouldDisplayFavouriteIcon: shouldDisplayFavouriteIcon,
          shouldDisplayAvatars: shouldDisplayAvatars,
        ),
        if (hasSubtitle || hasPrice || shouldDisplayAvatars) ...[
          const Gap(2),
          if (hasSubtitle)
            _WishSubtitleWithPrice(
              subtitle: subtitle!,
              price: price,
              currency: wish.currency,
              hasPrice: hasPrice,
            )
          else if (hasPrice)
            _WishPriceOnly(price: price!, currency: wish.currency)
          else if (shouldDisplayAvatars)
            const SizedBox(height: 14),
        ],
      ],
    );
  }
}

/// Widget affichant le titre du wish
class _WishTitle extends StatelessWidget {
  const _WishTitle({
    required this.name,
    required this.shouldDisplayFavouriteIcon,
    required this.shouldDisplayAvatars,
  });

  final String name;
  final bool shouldDisplayFavouriteIcon;
  final bool shouldDisplayAvatars;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        right: shouldDisplayFavouriteIcon ? 12 : 0,
      ),
      child: Transform.translate(
        offset: shouldDisplayAvatars ? const Offset(0, -6) : Offset.zero,
        child: Text(
          name,
          maxLines: 2,
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.small.copyWith(
            color: AppColors.darkGrey,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// Widget affichant le subtitle avec le prix optionnel
class _WishSubtitleWithPrice extends ConsumerWidget {
  const _WishSubtitleWithPrice({
    required this.subtitle,
    required this.price,
    required this.currency,
    required this.hasPrice,
  });

  final String subtitle;
  final double? price;
  final String currency;
  final bool hasPrice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceValue = price;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.smaller.copyWith(
              color: AppColors.makara,
              fontWeight: FontWeight.normal,
              height: 1.2,
            ),
          ),
        ),
        if (hasPrice && priceValue != null) ...[
          const Gap(8),
          Text(
            Formatters.currency(
              priceValue,
              currencyCode: currency,
              viewerCurrencyCode: ref.watch(viewerCurrencyProvider),
              locale: Localizations.localeOf(context).languageCode,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(
              color: AppColors.darkGrey,
              height: 1,
            ),
          ),
        ],
      ],
    );
  }
}

/// Widget affichant uniquement le prix
class _WishPriceOnly extends ConsumerWidget {
  const _WishPriceOnly({
    required this.price,
    required this.currency,
  });

  final double price;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          Formatters.currency(
            price,
            currencyCode: currency,
            viewerCurrencyCode: ref.watch(viewerCurrencyProvider),
            locale: Localizations.localeOf(context).languageCode,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.small.copyWith(
            color: AppColors.darkGrey,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Widget affichant l'icône de favori
class _FavoriteIconButton extends StatelessWidget {
  const _FavoriteIconButton({
    super.key,
    required this.isFavourite,
    required this.onChanged,
  });

  final bool isFavourite;
  final FavouriteChanged? onChanged;

  @override
  Widget build(BuildContext context) {
    return OptimisticFavourite(
      isFavourite: isFavourite,
      onChanged: onChanged,
      builder: (context, {required isFavourite, required onPressed}) =>
          Semantics(
        // Same labels as the detail heart. No tooltip: a long press on the
        // card enters selection mode.
        label: onPressed == null
            ? null
            : isFavourite
                ? context.l10n.removeFromFavourites
                : context.l10n.addToFavourites,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.hardEdge,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              child: Icon(
                isFavourite ? Icons.favorite : Icons.favorite_border,
                color: isFavourite ? AppColors.favorite : AppColors.makara,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionCheckIcon extends StatelessWidget {
  const _SelectionCheckIcon({
    required this.color,
  });

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.background,
          width: 2,
        ),
      ),
      child: const Icon(
        Icons.check,
        color: AppColors.background,
        size: 16,
      ),
    );
  }
}

/// Widget qui affiche les avatars des utilisateurs qui ont réservé ce wish
class _WishReserversAvatars extends ConsumerWidget {
  const _WishReserversAvatars({
    required this.wish,
  });

  final Wish wish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNames = wish.takenByUser
        .map(
          (t) => ref.watchDisplayName(
            t.userId,
            t.userPseudo ?? 'Utilisateur inconnu',
          ),
        )
        .toList();
    final avatarUrls = wish.takenByUser.map((t) => t.userAvatarUrl).toList();

    if (avatarUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    final tooltipMessage = userNames.length == 1
        ? userNames.first
        : userNames.map((name) => '• $name').join('\n');

    return Tooltip(
      message: tooltipMessage,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 2),
      waitDuration: Duration.zero,
      child: StackedAvatars(
        avatarUrls: avatarUrls,
      ),
    );
  }
}
