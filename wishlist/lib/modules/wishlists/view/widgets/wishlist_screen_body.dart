import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/modules/wishlists/infra/wishlist_screen_data_realtime_provider.dart';
import 'package:wishlist/modules/wishlists/view/default_received_day.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_search_bar.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_selection_card.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_card.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_section.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishs_tab.dart';
import 'package:wishlist/modules/wishlists/view/wishlist_screen_display_provider.dart';
import 'package:wishlist/modules/wishlists/view/wishlist_screen_notifier.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/inert.dart';

class WishlistScreenBody extends ConsumerWidget {
  const WishlistScreenBody({
    super.key,
    required this.wishlistId,
    required this.wishlistScreenData,
    required this.isMyWishlist,
    this.receivedOn,
  });

  static const Duration _cardsFadeDuration = Duration(milliseconds: 250);

  final int wishlistId;
  final WishlistScreenData wishlistScreenData;
  final bool isMyWishlist;

  /// The party day the list was opened for, handed to the wish detail
  final DateTime? receivedOn;

  void _onTapWish(
    BuildContext context,
    WidgetRef ref,
    Wish wish, {
    required IList<Wish> wishsToDisplay,
    required WishlistStatsCardType cardType,
  }) {
    final screenState = ref.read(wishlistScreenNotifierProvider(wishlistId));

    if (screenState.isSelectionMode) {
      ref
          .read(wishlistScreenNotifierProvider(wishlistId).notifier)
          .toggleWishSelection(wish.id);
      return;
    }

    final wishIds = wishsToDisplay.map((w) => w.id).toList();

    ConsultWishRoute(
      wish.wishlistId,
      wish.id,
      wishIds: wishIds,
      receivedOn: receivedOn == null ? null : formatReceivedOn(receivedOn!),
      quantityDisplay: cardType == WishlistStatsCardType.pending
          ? WishQuantityDisplay.pending
          : WishQuantityDisplay.booked,
    ).push(context);
  }

  WishsTab _buildWishsTab(
    BuildContext context,
    WidgetRef ref, {
    required Wishlist wishlist,
    required IList<Wish> wishs,
    required bool shouldDisplay,
    required WishlistStatsCardType cardType,
    required bool isWishsBookedHidden,
    required WishlistScreenState screenState,
    required WishlistScreenNotifier notifier,
    Map<int, int>? quantityOverrideMap,
  }) {
    // Only the owner is asked whether they received a wish. An ISet: select
    // compares with ==, two Sets are only equal when identical.
    final receiptRequestWishIds = isMyWishlist
        ? ref.watch(
            pendingReceiptRequestsProvider.select(
              (requests) => <int>{
                for (final request
                    in requests.valueOrNull ?? const <ReceiptRequest>[])
                  request.wishId,
              }.lock,
            ),
          )
        : const ISetConst<int>({});
    return WishsTab(
      wishlist: wishlist,
      wishsToDisplay: wishs,
      shouldDisplayWishs: shouldDisplay,
      statCardSelected: cardType,
      isWishsBookedHidden: isWishsBookedHidden,
      isMyWishlist: isMyWishlist,
      quantityOverrideMap: quantityOverrideMap,
      receiptRequestWishIds: receiptRequestWishIds,
      onTapWish: (
        context,
        wish, {
        required wishsToDisplay,
        cardType,
      }) =>
          _onTapWish(
        context,
        ref,
        wish,
        wishsToDisplay: wishsToDisplay,
        cardType: cardType!,
      ),
      onAddWish: (context, wishlist) =>
          CreateWishRoute(wishlistId: wishlist.id).push(context),
      onFavouriteChanged: (wish, {required isFavourite}) async {
        try {
          await notifier.setFavourite(wish.id, isFavourite: isFavourite);
          return true;
        } catch (e, stackTrace) {
          if (context.mounted) {
            showGenericError(context, error: e, stackTrace: stackTrace);
          }
          return false;
        }
      },
      onRefresh: notifier.refreshData,
      isSelectionMode: screenState.isSelectionMode,
      selectedWishIds: screenState.selectedWishIds,
      onLongPressWish: isMyWishlist ? notifier.enableSelectionMode : null,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenState = ref.watch(wishlistScreenNotifierProvider(wishlistId));
    final notifier =
        ref.read(wishlistScreenNotifierProvider(wishlistId).notifier);

    final wishlist = wishlistScreenData.wishlist;

    // Le calcul des listes ne dépend que des données, du tri et de la
    // recherche : la sélection et la carte de stats ne le relancent pas
    final display = ref.watch(wishlistScreenDisplayProvider(wishlistId));
    final wishs = display.all;
    final wishsBooked = display.booked;
    final bookedQuantityOverrides = display.bookedQuantityOverrides;
    final isWishsBookedHidden = display.bookingsHidden;
    final pendingQuantityOverrides = display.pendingQuantityOverrides;
    final wishsPending = display.pending;

    final nbWishsPending = wishsPending.length;
    final nbWishsBooked = wishsBooked.length;

    // Wishs affichés par l'onglet courant, avec la recherche et le tri en
    // cours : ceux que "Tout sélectionner" coche
    final visibleWishIds = switch (screenState.statCardSelected) {
      WishlistStatsCardType.pending =>
        isWishsBookedHidden ? display.allIds : display.availableIds,
      WishlistStatsCardType.booked =>
        isWishsBookedHidden ? const IListConst<int>([]) : display.bookedIds,
    };
    final areAllVisibleSelected = screenState.areAllSelected(visibleWishIds);

    return Column(
      children: [
        // La carte de sélection prend la place des stats, qui restent dans
        // l'arbre (invisibles, sans touche ni focus) pour lui donner
        // exactement leur hauteur
        Stack(
          children: [
            Inert(
              inert: screenState.isSelectionMode,
              child: AnimatedOpacity(
                duration: _cardsFadeDuration,
                opacity: screenState.isSelectionMode ? 0 : 1,
                child: WishlistStatsSection(
                  statCardSelected: screenState.statCardSelected,
                  nbWishsTotal: wishs.length,
                  nbWishsPending: nbWishsPending,
                  nbWishsBooked: nbWishsBooked,
                  isWishsBookedHidden: isWishsBookedHidden,
                  onTapStatCard: notifier.selectStatCard,
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: WishlistStatsSection.padding,
                child: AnimatedSwitcher(
                  duration: _cardsFadeDuration,
                  layoutBuilder: inertSwitcherLayout(fit: StackFit.expand),
                  child: screenState.isSelectionMode
                      // Inerte pendant une action sur la sélection, comme la
                      // barre d'actions
                      ? Inert(
                          inert: screenState.isSelectionActionRunning,
                          child: WishlistSelectionCard(
                            selectedCount: screenState.selectedWishIds.length,
                            onSelectAll: areAllVisibleSelected
                                ? null
                                : () => notifier.selectAll(visibleWishIds),
                            onExit: notifier.exitSelectionMode,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        WishlistSearchBar(
          searchController: notifier.searchController,
          searchFocusNode: notifier.searchFocusNode,
          searchQuery: screenState.searchQuery,
          wishSort: screenState.wishSort,
          onSortChanged: notifier.updateSort,
          onClearFocus: () => FocusScope.of(context).requestFocus(FocusNode()),
        ),
        Expanded(
          child: PageView(
            // En mode sélection, l'onglet reste celui où la sélection a
            // commencé : c'est lui que "Tout sélectionner" coche
            physics: screenState.isSelectionMode
                ? const NeverScrollableScrollPhysics()
                : null,
            controller: notifier.pageController,
            onPageChanged: notifier.onPageChanged,
            children: [
              _buildWishsTab(
                context,
                ref,
                wishlist: wishlist,
                wishs: wishsPending,
                shouldDisplay: nbWishsPending > 0,
                cardType: WishlistStatsCardType.pending,
                isWishsBookedHidden: isWishsBookedHidden,
                screenState: screenState,
                notifier: notifier,
                quantityOverrideMap: pendingQuantityOverrides.unlockView,
              ),
              _buildWishsTab(
                context,
                ref,
                wishlist: wishlist,
                wishs: wishsBooked,
                shouldDisplay: nbWishsBooked > 0 && !isWishsBookedHidden,
                cardType: WishlistStatsCardType.booked,
                isWishsBookedHidden: isWishsBookedHidden,
                screenState: screenState,
                notifier: notifier,
                quantityOverrideMap: bookedQuantityOverrides.unlockView,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
