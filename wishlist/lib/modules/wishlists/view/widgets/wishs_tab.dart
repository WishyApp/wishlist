import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/gen/assets.gen.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wish_card.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_card.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/page_layout_empty/page_layout_empty_content.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_refresh_indicator.dart';
import 'package:wishlist/shared/utils/wishlist_illustration_extension.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';

class WishsTab extends StatelessWidget {
  const WishsTab({
    super.key,
    required this.wishlist,
    required this.wishsToDisplay,
    required this.shouldDisplayWishs,
    required this.statCardSelected,
    required this.isWishsBookedHidden,
    required this.isMyWishlist,
    required this.onTapWish,
    required this.onAddWish,
    required this.onFavouriteChanged,
    required this.onRefresh,
    this.isSelectionMode = false,
    this.selectedWishIds = const {},
    this.onLongPressWish,
    this.quantityOverrideMap,
    this.receiptRequestWishIds = const ISetConst({}),
  });

  static const double _verticalPadding = 16;

  /// Laisse le contenu au-dessus du bouton d'ajout et de la barre d'actions
  /// du mode sélection (WishlistSelectionActionBar)
  static const double _actionsBottomPadding = 120;

  final Wishlist wishlist;
  final IList<Wish> wishsToDisplay;
  final bool shouldDisplayWishs;
  final WishlistStatsCardType statCardSelected;
  final bool isWishsBookedHidden;
  final bool isMyWishlist;
  final Function(
    BuildContext,
    Wish, {
    required IList<Wish> wishsToDisplay,
    WishlistStatsCardType? cardType,
  }) onTapWish;
  final Function(BuildContext, Wishlist) onAddWish;
  final Future<bool> Function(Wish wish, {required bool isFavourite})
      onFavouriteChanged;
  final Future<void> Function() onRefresh;
  final bool isSelectionMode;
  final Set<int> selectedWishIds;
  final Function(int)? onLongPressWish;
  final Map<int, int>? quantityOverrideMap;

  /// Wishes someone asks the owner about (did they receive it?): a badge on
  /// their card.
  final ISet<int> receiptRequestWishIds;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final isPendingTab = statCardSelected == WishlistStatsCardType.pending;

    final pageLayoutEmptyContentTitle = isPendingTab
        ? l10n.wishlistNoWish
        : isWishsBookedHidden
            ? l10n.wishlistNoWishBookedDisplayed
            : l10n.wishlistNoWishBooked;

    // Réservations masquées par le propriétaire : il y en a peut-être, on
    // n'affiche donc pas le caddie vide mais la scène de la wishlist.
    final illustrationUrl = isPendingTab || isWishsBookedHidden
        ? wishlist.noWishIllustration
        : Assets.svg.noBookedWish;

    // En mode sélection, l'ajout est masqué, comme le "+"
    final shouldShowCallToAction = isMyWishlist &&
        !isSelectionMode &&
        (!isWishsBookedHidden || isPendingTab);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        left: _verticalPadding,
        right: _verticalPadding,
        top: _verticalPadding,
      ),
      decoration: const BoxDecoration(
        color: AppColors.gainsboro,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return shouldDisplayWishs
              ? _WishList(
                  wishlist: wishlist,
                  wishsToDisplay: wishsToDisplay,
                  isMyWishlist: isMyWishlist,
                  statCardSelected: statCardSelected,
                  onTapWish: onTapWish,
                  onFavouriteChanged: onFavouriteChanged,
                  onRefresh: onRefresh,
                  isSelectionMode: isSelectionMode,
                  selectedWishIds: selectedWishIds,
                  onLongPressWish: onLongPressWish,
                  quantityOverrideMap: quantityOverrideMap,
                  receiptRequestWishIds: receiptRequestWishIds,
                )
              : _EmptyState(
                  constraints: constraints,
                  title: pageLayoutEmptyContentTitle,
                  illustrationUrl: illustrationUrl,
                  shouldShowCallToAction: shouldShowCallToAction,
                  wishlist: wishlist,
                  onAddWish: onAddWish,
                  // Hors sélection, rien ne recouvre l'écran vide
                  reservesActionsSpace: isSelectionMode,
                );
        },
      ),
    );
  }
}

class _WishList extends StatelessWidget {
  const _WishList({
    required this.wishlist,
    required this.wishsToDisplay,
    required this.isMyWishlist,
    required this.statCardSelected,
    required this.onTapWish,
    required this.onFavouriteChanged,
    required this.onRefresh,
    this.isSelectionMode = false,
    this.selectedWishIds = const {},
    this.onLongPressWish,
    this.quantityOverrideMap,
    this.receiptRequestWishIds = const ISetConst({}),
  });

  static const double _itemSpacing = 8;

  final Wishlist wishlist;
  final IList<Wish> wishsToDisplay;
  final bool isMyWishlist;
  final WishlistStatsCardType statCardSelected;
  final Function(
    BuildContext,
    Wish, {
    required IList<Wish> wishsToDisplay,
    WishlistStatsCardType? cardType,
  }) onTapWish;
  final Future<bool> Function(Wish wish, {required bool isFavourite})
      onFavouriteChanged;
  final Future<void> Function() onRefresh;
  final bool isSelectionMode;
  final Set<int> selectedWishIds;
  final Function(int)? onLongPressWish;
  final Map<int, int>? quantityOverrideMap;
  final ISet<int> receiptRequestWishIds;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: AnimatedListView<Wish>(
        items: wishsToDisplay.toList(),
        padding: EdgeInsets.only(
          bottom: WishsTab._actionsBottomPadding + bottomInset,
        ),
        animationDuration: const Duration(milliseconds: 500),
        itemSpacing: _WishList._itemSpacing,
        itemEquality: (oldItem, newItem) => oldItem.id == newItem.id,
        itemBuilder: (context, wish, index) {
          return WishCard(
            wish: wish,
            onTap: () => onTapWish(
              context,
              wish,
              wishsToDisplay: wishsToDisplay,
              cardType: statCardSelected,
            ),
            onFavouriteChanged: ({required isFavourite}) =>
                onFavouriteChanged(wish, isFavourite: isFavourite),
            isMyWishlist: isMyWishlist,
            cardType: statCardSelected,
            onLongPress: onLongPressWish != null
                ? () => onLongPressWish!(wish.id)
                : null,
            isSelected: selectedWishIds.contains(wish.id),
            quantityOverride: quantityOverrideMap?[wish.id],
            showReceiptRequestBadge: receiptRequestWishIds.contains(wish.id),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.constraints,
    required this.title,
    required this.illustrationUrl,
    required this.shouldShowCallToAction,
    required this.wishlist,
    required this.onAddWish,
    required this.reservesActionsSpace,
  });

  static const double _topPadding = 16;
  static const double _illustrationHeightRatio = 0.5;

  final BoxConstraints constraints;
  final String title;
  final String illustrationUrl;
  final bool shouldShowCallToAction;
  final Wishlist wishlist;
  final Function(BuildContext, Wishlist) onAddWish;

  /// Réserve la place de la barre d'actions, posée sur le bas de l'écran
  final bool reservesActionsSpace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom +
        (reservesActionsSpace ? WishsTab._actionsBottomPadding : 0);

    return Padding(
      padding: EdgeInsets.only(top: _topPadding, bottom: bottomInset),
      child: PageLayoutEmptyContent(
        illustrationUrl: illustrationUrl,
        illustrationHeight:
            (constraints.maxHeight - bottomInset) * _illustrationHeightRatio,
        title: title,
        titleTextStyle: AppTextStyles.medium,
        callToAction: shouldShowCallToAction ? l10n.wishlistAddWish : null,
        onCallToAction:
            shouldShowCallToAction ? () => onAddWish(context, wishlist) : null,
      ),
    );
  }
}
