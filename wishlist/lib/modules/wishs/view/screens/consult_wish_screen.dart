import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_pill.dart';
import 'package:wishlist/modules/wishs/view/copy_wish.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_back_button.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_image.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_wish_info_container.dart';
import 'package:wishlist/modules/wishs/view/widgets/copy_wish_button.dart';
import 'package:wishlist/modules/wishs/view/widgets/wish_load_error.dart';
import 'package:wishlist/shared/infra/completed_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_streams_providers.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/providers/wishlist_theme_provider.dart';
import 'package:wishlist/shared/utils/retry_providers_extension.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';

enum WishQuantityDisplay { total, pending, booked, myBooked, completed }

class ConsultWishScreen extends ConsumerStatefulWidget {
  const ConsultWishScreen({
    super.key,
    required this.wishIds,
    required this.initialIndex,
    this.showActions = true,
    this.quantityDisplay = WishQuantityDisplay.total,
    this.completedByUserId,
    this.receivedOn,
  });

  final List<int> wishIds;
  final int initialIndex;
  final bool showActions;
  final WishQuantityDisplay quantityDisplay;

  /// With [WishQuantityDisplay.completed], the user whose receipts give the
  /// quantity (a friend's completed wishes): the current user's when null.
  /// Read directly rather than through the owner of the wishlist, which is
  /// unknown once the wishlist is archived.
  final String? completedByUserId;

  /// The party day the wishlist was opened for: the day proposed by default
  /// when marking a wish received.
  final DateTime? receivedOn;

  @override
  ConsumerState<ConsultWishScreen> createState() => _ConsultWishScreenState();
}

class _ConsultWishScreenState extends ConsumerState<ConsultWishScreen> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wishIds = widget.wishIds;

    // Each page watches its own providers (see _ConsultWishPage), so a stream
    // emission only rebuilds that page. allowImplicitScrolling builds the
    // neighbouring pages in advance so their streams are already loaded when
    // the user swipes.
    return PageView.builder(
      controller: _pageController,
      allowImplicitScrolling: true,
      itemCount: wishIds.length,
      itemBuilder: (context, index) {
        return _ConsultWishPage(
          key: ValueKey(wishIds[index]),
          wishId: wishIds[index],
          showActions: widget.showActions,
          quantityDisplay: widget.quantityDisplay,
          completedByUserId: widget.completedByUserId,
          receivedOn: widget.receivedOn,
        );
      },
    );
  }
}

/// One page of the [ConsultWishScreen] carousel. It watches its own providers
/// so that updates of another page's wish do not rebuild this one.
class _ConsultWishPage extends ConsumerWidget {
  const _ConsultWishPage({
    super.key,
    required this.wishId,
    required this.showActions,
    required this.quantityDisplay,
    required this.completedByUserId,
    required this.receivedOn,
  });

  final int wishId;
  final bool showActions;
  final WishQuantityDisplay quantityDisplay;
  final String? completedByUserId;
  final DateTime? receivedOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wish = ref.watch(watchWishByIdProvider(wishId));
    return _buildSingleWish(context, ref, wish, context.l10n);
  }

  List<StreamSource> _sourceProviders(
    int wishId,
    int? wishlistId,
  ) {
    return [
      watchWishByIdProvider(wishId),
      if (wishlistId != null) watchWishlistByIdProvider(wishlistId),
    ];
  }

  Widget _buildSingleWish(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<Wish> wish,
    AppLocalizations l10n,
  ) {
    return wish.when(
      data: (wishData) {
        // Le droit d'édition vient du propriétaire de la wishlist, jamais
        // de l'URL (deep link).
        final wishlistAsync =
            ref.watch(watchWishlistByIdProvider(wishData.wishlistId));
        final ownerId = wishlistAsync.value?.idOwner;
        final currentUserId = ref.watch(currentUserIdProvider);
        // Members (owner and accepted collaborators) manage the wishes
        final isMyWishlist =
            wishlistAsync.value?.isMember(currentUserId) ?? false;
        // Les réceptions qui comptent sont celles du propriétaire de la
        // wishlist (les miennes si elle est à moi, sinon les siennes) : le
        // même provider dans les deux cas.
        final ownerReceiptsAsync = ownerId == null
            ? null
            : ref.watch(completedWishesByUserRealtimeProvider(ownerId));
        // Tant que les réceptions ne sont pas connues (chargement, ou
        // échec du premier chargement), la quantité reçue vaudrait 0 à tort :
        // un wish déjà reçu afficherait « Je veux l'offrir ». D'où null =
        // inconnue : seules les actions qui en dépendent sont masquées (pas
        // Modifier ni l'annulation d'une réservation). Même logique que
        // isOwnershipKnown ci-dessous (hasValue, pas hasError).
        final ownerReceipts = ownerReceiptsAsync?.value;
        final ownerReceivedQuantity = ownerReceipts == null
            ? null
            : ownerReceipts
                    .where((item) => item.wish.id == wishData.id)
                    .firstOrNull
                    ?.quantity ??
                0;
        final quantityToDisplay = _quantityToDisplay(
          ref,
          wishData,
          ownerReceivedQuantity: ownerReceivedQuantity,
          ignoreBookings:
              wishlistAsync.value?.hidesBookingsFrom(currentUserId) ?? false,
        );
        // Tant que le propriétaire n'est pas connu, on masque les actions
        // pour ne pas afficher brièvement celles d'un invité au propriétaire.
        // hasValue (et non hasError) : si le premier chargement échoue,
        // le propriétaire reste inconnu et on ne montre pas les actions
        // d'un invité. Après un premier succès, Riverpod conserve la
        // valeur précédente lors d'une erreur de rechargement.
        final isOwnershipKnown = wishlistAsync.hasValue;
        // Copy into one of my wishlists: my own wish (a duplicate) or someone
        // else's. Not on read-only screens, nor before knowing which it is.
        final canCopy =
            showActions && isOwnershipKnown && currentUserId != null;
        final wishlistThemeAsync =
            ref.watch(wishlistThemeProvider(wishData.wishlistId));

        return wishlistThemeAsync.when(
          data: (wishlistTheme) {
            final descriptionText = wishData.description.isNotEmpty
                ? wishData.description
                : l10n.noDescription;

            return Scaffold(
              backgroundColor: AppColors.gainsboro,
              body: AnimatedTheme(
                data: wishlistTheme,
                child: SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.centerRight,
                              children: [
                                const ConsultWishBackButton(),
                                Padding(
                                  padding: const EdgeInsets.only(right: 16),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ReceiptRequestPill(
                                        wishId: wishData.id,
                                        isMyWishlist: isMyWishlist,
                                        enabled:
                                            showActions && isOwnershipKnown,
                                        trailingWidth: canCopy
                                            ? CopyWishButton.footprint + 8
                                            : 0,
                                      ),
                                      if (canCopy) ...[
                                        const Gap(8),
                                        // A context under the wishlist theme:
                                        // the dialog takes its colours from it
                                        Builder(
                                          builder: (themedContext) =>
                                              CopyWishButton(
                                            semanticLabel: isMyWishlist
                                                ? l10n.duplicateWish
                                                : l10n.addToMyWishes,
                                            onPressed: () => copyWish(
                                              themedContext,
                                              ref,
                                              wish: wishData,
                                              isMyWish: isMyWishlist,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Gap(16),
                            ConsultWishImage(
                              wish: wishData,
                              quantityToDisplay: quantityToDisplay,
                            ),
                            const Gap(32),
                            ConsultWishInfoContainer(
                              wish: wishData,
                              descriptionText: descriptionText,
                              isMyWishlist: isMyWishlist,
                              showActions: showActions && isOwnershipKnown,
                              ownerReceivedQuantity: ownerReceivedQuantity,
                              receivedOn: receivedOn,
                              // An invitee does not book on the list yet
                              canBook: wishlistAsync.value
                                      ?.collaboratorOf(currentUserId) ==
                                  null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => _loadingScaffold(context),
          error: (error, _) => WishLoadError(
            error: error,
            onRetry: () =>
                ref.retryFailed(_sourceProviders(wishId, wishData.wishlistId)),
            isRetrying: ref
                .isRetryingAny(_sourceProviders(wishId, wishData.wishlistId)),
          ),
        );
      },
      error: (error, stackTrace) => WishLoadError(
        error: error,
        onRetry: () => ref.retryFailed(_sourceProviders(wishId, null)),
        isRetrying: ref.isRetryingAny(_sourceProviders(wishId, null)),
      ),
      loading: () => _loadingScaffold(context),
    );
  }

  Widget _loadingScaffold(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gainsboro,
      appBar: AppBar(
        leading: AppBackButton.implied(context),
        backgroundColor: AppColors.gainsboro,
      ),
      body: const Center(child: CircularProgressIndicator()),
    );
  }

  int _quantityToDisplay(
    WidgetRef ref,
    Wish wish, {
    required int? ownerReceivedQuantity,
    required bool ignoreBookings,
  }) {
    switch (quantityDisplay) {
      case WishQuantityDisplay.total:
        return wish.quantity;
      case WishQuantityDisplay.pending:
        // Réceptions inconnues : pas de badge plutôt qu'une quantité fausse.
        if (ownerReceivedQuantity == null) {
          return 0;
        }
        // Propriétaire qui ne voit pas les réservations : elles ne se
        // déduisent pas de l'attente.
        return wish.pendingQuantity(
          receivedQuantity: ownerReceivedQuantity,
          ignoreBookings: ignoreBookings,
        );
      case WishQuantityDisplay.booked:
        if (ownerReceivedQuantity == null) {
          return 0;
        }
        return wish.remainingBookedQuantity(
          receivedQuantity: ownerReceivedQuantity,
        );
      case WishQuantityDisplay.myBooked:
        final currentUserId = ref.watch(currentUserIdProvider);
        return wish.takenByUser
                .where((reservation) => reservation.userId == currentUserId)
                .firstOrNull
                ?.quantity ??
            0;
      case WishQuantityDisplay.completed:
        // Les réceptions de la liste d'où l'on vient (les miennes, ou celles
        // d'un ami), pas celles du propriétaire de la wishlist : une wishlist
        // archivée ne donne plus son propriétaire.
        final completedByUserId = this.completedByUserId;
        final completedWishes = ref.watch(
          completedByUserId == null
              ? completedWishesRealtimeProvider
              : completedWishesByUserRealtimeProvider(completedByUserId),
        );
        if (!completedWishes.hasValue) {
          return 0;
        }
        return completedWishes.requireValue
                .where((item) => item.wish.id == wish.id)
                .firstOrNull
                ?.quantity ??
            0;
    }
  }
}
