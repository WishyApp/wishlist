import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/completed_wishes/view/widgets/wishes_completed_snack_bar.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_box_shadow.dart';
import 'package:wishlist/modules/wishs/view/widgets/group_gift_progress_section.dart';
import 'package:wishlist/modules/wishs/view/widgets/scrollable_content_with_indicator.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/completed_wish_mutations_provider.dart';
import 'package:wishlist/shared/infra/completed_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_streams_providers.dart';
import 'package:wishlist/shared/infra/wish_contribution_service.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/infra/wish_taken_by_user_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/utils/formatters.dart';
import 'package:wishlist/shared/utils/link_utils.dart';
import 'package:wishlist/shared/widgets/dialogs/completion_date_dialog.dart';
import 'package:wishlist/shared/widgets/dialogs/confirm_dialog.dart';
import 'package:wishlist/shared/widgets/dialogs/contribution_dialog.dart';
import 'package:wishlist/shared/widgets/dialogs/quantity_selection_dialog.dart';
import 'package:wishlist/shared/widgets/optimistic_favourite.dart';

class ConsultWishInfoContainer extends ConsumerWidget {
  const ConsultWishInfoContainer({
    super.key,
    required this.wish,
    required this.descriptionText,
    required this.ownerReceivedQuantity,
    this.isMyWishlist = false,
    this.showActions = true,
    this.receivedOn,
    this.canBook = true,
  });

  final Wish wish;

  /// False for a user invited to the wishlist, not a member yet: the database
  /// refuses their bookings (a co-beneficiary to be), so "give it" and
  /// "modify" are not offered. Cancelling a booking they hold still is.
  final bool canBook;
  final String descriptionText;
  final bool isMyWishlist;
  final bool showActions;

  /// The party day the wishlist was opened for, proposed by default when
  /// marking the wish received (today when null).
  final DateTime? receivedOn;

  /// Quantité de ce wish déjà reçue par le propriétaire de la wishlist, ou
  /// null tant que ses réceptions ne sont pas connues : elle vaudrait 0 à
  /// tort, donc les actions qui en dépendent (offrir, modifier ma
  /// réservation, marquer comme reçu) sont masquées.
  final int? ownerReceivedQuantity;

  /// Returns false when the change failed (the error is already shown), so
  /// the heart can roll back its optimistic value.
  Future<bool> _onFavouriteChanged(
    BuildContext context,
    WidgetRef ref, {
    required bool isFavourite,
  }) async {
    try {
      await ref
          .read(wishMutationsProvider.notifier)
          .setFavourite(wish.id, isFavourite: isFavourite);
      return true;
    } catch (e, stackTrace) {
      if (context.mounted) {
        showGenericError(context, error: e, stackTrace: stackTrace);
      }
      return false;
    }
  }

  Future<void> _onOpenLinkTap(BuildContext context, Uri linkUri) async {
    var isLaunched = false;
    try {
      isLaunched =
          await launchUrl(linkUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      isLaunched = false;
    }

    if (!isLaunched && context.mounted) {
      showAppSnackBar(
        context,
        context.l10n.linkNotValid,
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _onGiveItTap(
    BuildContext context,
    WidgetRef ref, {
    required int receivedQuantity,
  }) async {
    // Same source as build(): null while signed out (the screen is leaving),
    // where nothing can be booked.
    final currentUserId = ref.read(currentUserIdProvider);
    if (currentUserId == null) {
      return;
    }
    final isWishTakenByMe = wish.takenByUser.any(
      (element) => element.userId == currentUserId,
    );

    var currentQuantity = 0;
    if (isWishTakenByMe) {
      final userReservation = wish.takenByUser.firstWhere(
        (element) => element.userId == currentUserId,
      );
      currentQuantity = userReservation.quantity;
    }

    // Si l'utilisateur a déjà réservé OU si quantité disponible > 1,
    // afficher le dialog de sélection
    final bookableQuantity =
        wish.bookableQuantity(receivedQuantity: receivedQuantity);
    if (isWishTakenByMe || bookableQuantity > 1) {
      // This screen is popped along with the dialog: what the offer needs
      // is kept from the navigator and the container, which outlive it.
      final navigatorContext = Navigator.of(context).context;
      final container = ProviderScope.containerOf(context, listen: false);
      final isNewBooking = await showQuantitySelectionDialog(
        context,
        ref,
        wish: wish,
        initialQuantity: isWishTakenByMe ? currentQuantity : 1,
        isModifying: isWishTakenByMe,
        receivedQuantity: receivedQuantity,
      );
      if (isNewBooking && navigatorContext.mounted) {
        // The dialog pops this screen right after its confirm handler: wait
        // for that frame so the sheet is never what gets popped.
        await WidgetsBinding.instance.endOfFrame;
        if (!navigatorContext.mounted) {
          return;
        }
        await maybeAskPushPermissionWith(
          navigatorContext,
          container,
          PushAskReason.wishBooked,
        );
      }
      return;
    }

    // Si quantité disponible = 1 et pas encore réservé, réserver directement
    try {
      await ref.read(wishTakenByUserServiceProvider).wishTakenByUser(
            wish,
            quantity: 1,
          );

      if (context.mounted) {
        // The pop takes this screen away: the notifications offer keeps the
        // navigator's context and the container, which outlive it.
        final navigatorContext = Navigator.of(context).context;
        final container = ProviderScope.containerOf(context, listen: false);
        context.pop();
        showAppSnackBar(
          context,
          context.l10n.wishReservedSuccess,
          type: SnackBarType.success,
        );
        await maybeAskPushPermissionWith(
          navigatorContext,
          container,
          PushAskReason.wishBooked,
        );
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        showGenericError(context, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _onMarkAsCompletedTap(
    BuildContext context,
    WidgetRef ref, {
    required int completedQuantity,
  }) async {
    final l10n = context.l10n;
    final needsQuantity = wish.quantity > 1;

    final completedAt = await showCompletionDateDialog(
      context,
      title: l10n.completionDateDialogTitle(1),
      explanation: l10n.completionDateDialogExplanation(1),
      initialValue: receivedOn,
      confirmButtonLabel:
          needsQuantity ? l10n.continueButton : l10n.completeButton,
    );
    if (completedAt == null || !context.mounted) {
      return;
    }

    // Relue après le dialog : le wish a pu être complété ailleurs pendant
    // qu'il était ouvert, et la quantité ne doit pas dépasser celle du wish.
    // Les réceptions du propriétaire de la wishlist : celles que l'écran
    // écoute. Un collaborateur reçoit les mêmes, mais l'écran n'écoute pas
    // les siennes : lues ici, elles seraient encore en chargement.
    final ownerId =
        ref.read(watchWishlistByIdProvider(wish.wishlistId)).value?.idOwner;
    final receipts = ownerId == null
        ? null
        : ref.read(completedWishesByUserRealtimeProvider(ownerId)).value;
    final alreadyCompletedQuantity = receipts == null
        ? completedQuantity
        : receipts.where((c) => c.wish.id == wish.id).firstOrNull?.quantity ??
            0;
    if (alreadyCompletedQuantity >= wish.quantity) {
      return;
    }

    if (needsQuantity) {
      final confirmed = await showCompleteWishQuantityDialog(
        context,
        ref,
        wish: wish,
        alreadyCompletedQuantity: alreadyCompletedQuantity,
        completedAt: completedAt,
      );
      if (!confirmed || !context.mounted) {
        return;
      }
    } else {
      try {
        await ref
            .read(completedWishMutationsProvider.notifier)
            .markAsCompleted(wish, completedAt: completedAt);
      } catch (e, stackTrace) {
        if (context.mounted) {
          showGenericError(context, error: e, stackTrace: stackTrace);
        }
        return;
      }
      if (!context.mounted) {
        return;
      }
    }

    showWishesCompletedSnackBar(context, 1);
    context.pop();
  }

  Future<void> _onCancelGiveItTap(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;

    await showConfirmDialog(
      context,
      title: l10n.cancelBookingDialogTitle,
      explanation: l10n.cancelBookingDialogExplanation,
      onConfirm: () async {
        try {
          await ref.read(wishTakenByUserServiceProvider).cancelWishTaken(wish);

          if (context.mounted) {
            context.pop();
          }
        } catch (e, stackTrace) {
          if (context.mounted) {
            showGenericError(context, error: e, stackTrace: stackTrace);
          }
        }
      },
    );
  }

  Future<void> _onWithdrawContributionTap(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;

    await showConfirmDialog(
      context,
      title: l10n.groupGiftWithdrawDialogTitle,
      explanation: l10n.groupGiftWithdrawDialogExplanation,
      onConfirm: () async {
        try {
          await ref.read(wishContributionServiceProvider).withdraw(wish);

          if (context.mounted) {
            context.pop();
            showAppSnackBar(
              context,
              l10n.groupGiftContributionWithdrawn,
              type: SnackBarType.success,
            );
          }
        } catch (e, stackTrace) {
          if (context.mounted) {
            showGenericError(context, error: e, stackTrace: stackTrace);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final linkUri = parseWebLink(wish.linkUrl);
    final potUri = wish.isGroupGift ? parseWebLink(wish.potUrl) : null;

    // Null while signed out (the screen is leaving): nothing is mine.
    final currentUserId = ref.watch(currentUserIdProvider);

    final isWishTakenByMe = wish.takenByUser.any(
      (element) => element.userId == currentUserId,
    );

    final receivedQuantity = ownerReceivedQuantity;
    final areReceiptsKnown = receivedQuantity != null;
    final isFullyCompleted = (receivedQuantity ?? 0) >= wish.quantity;
    // Ticking every booking by hand answers the waiting receipt requests, on
    // wishlists showing the bookings (trigger
    // sync_receipt_requests_with_received).
    // A member holding a booking (made before joining the wishlist) gives
    // the wish: they cancel the booking there, they do not receive it
    final canMarkAsCompleted = isMyWishlist &&
        areReceiptsKnown &&
        !isFullyCompleted &&
        !isWishTakenByMe;

    // Read-only screens (received wishes, friend details) pass
    // showActions: false, so the heart stays a plain indicator there.
    final canToggleFavourite = isMyWishlist && showActions;

    final hasQuantity = wish.quantity > 1;
    // La quantité déjà reçue par le propriétaire consomme d'abord les
    // réservations, le serveur refuse une réservation au-delà de
    // quantité - max(réservé, reçu).
    final hasAvailableQuantity =
        wish.bookableQuantity(receivedQuantity: receivedQuantity ?? 0) > 0;

    // Logique d'affichage des boutons basée sur la réservation de l'utilisateur
    final shouldShowGiveItButton =
        canBook && areReceiptsKnown && !isWishTakenByMe && hasAvailableQuantity;
    // Once my gift is given, cancelling or lowering my booking would lower the
    // booked total and make the other bookings look given too (the received
    // quantity consumes the bookings first). Same rule as
    // BookedWishWithDetails.isGiven; not gated on the receipts so a failed
    // load keeps the cancel button. The server refuses it too once the owner
    // confirmed (booking_already_received).
    final myBookedQuantity = wish.takenByUser
        .where((element) => element.userId == currentUserId)
        .fold(0, (sum, booking) => sum + booking.quantity);
    final received = receivedQuantity ?? 0;
    final isReceivedByOwner = received > 0 &&
        received >= max(wish.totalBookedQuantity, myBookedQuantity);
    final isConfirmedReceived = isWishTakenByMe &&
        ref.watch(
          bookedWishesRealtimeProvider.select(
            (bookings) =>
                bookings.value
                    ?.where((booking) => booking.wish.id == wish.id)
                    .firstOrNull
                    ?.receiptRequest
                    ?.isReceived ??
                false,
          ),
        );
    final isMyBookingGiven =
        isWishTakenByMe && (isReceivedByOwner || isConfirmedReceived);
    final shouldShowModifyButton = canBook &&
        areReceiptsKnown &&
        isWishTakenByMe &&
        hasQuantity &&
        !isMyBookingGiven;
    final shouldShowCancelButton = isWishTakenByMe && !isMyBookingGiven;

    final price = wish.price;
    final viewerCurrency = ref.watch(viewerCurrencyProvider);
    final locale = Localizations.localeOf(context).languageCode;
    // Nothing until the profile currency is known (before that the viewer
    // currency is only the phone's guess) and the rates can convert: no
    // placeholder, no layout jump.
    final profileCurrencyKnown =
        ref.watch(currentUserCurrencyProvider).hasValue;
    final converted = price == null ||
            !profileCurrencyKnown ||
            wish.currency == viewerCurrency
        ? null
        : ref.watch(exchangeRatesProvider).value?.convert(
              price,
              from: wish.currency,
              to: viewerCurrency,
            );
    final convertedPrice = converted == null
        ? null
        : Formatters.currency(
            converted,
            currencyCode: viewerCurrency,
            viewerCurrencyCode: viewerCurrency,
            locale: locale,
          );

    const spacing = 12.0;
    const padding = 16.0;

    // The sheet extends under the bottom system inset (home indicator,
    // navigation bar) so its background reaches the screen edge, while its
    // content stays above it.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    // Group gift: friends pledge instead of booking. Pledges are frozen once
    // the owner received the wish (guard_received_group_gift), and none is
    // offered while the receipts are unknown.
    final myContribution = wish.groupGiftProgress?.myAmount;
    final hasContributed = myContribution != null;
    final isGroupGiftReceived = (receivedQuantity ?? 0) >= wish.quantity;
    final shouldShowContributeButton = wish.isGroupGift &&
        !isMyWishlist &&
        canBook &&
        areReceiptsKnown &&
        !isGroupGiftReceived &&
        (hasContributed || !wish.isGroupGiftComplete);
    final shouldShowWithdrawButton = wish.isGroupGift &&
        hasContributed &&
        !isMyWishlist &&
        areReceiptsKnown &&
        !isGroupGiftReceived;

    late final bool showPrimaryAction;
    late final VoidCallback? primaryActionOnPressed;
    late final String primaryActionText;

    if (isMyWishlist) {
      showPrimaryAction = true;
      primaryActionOnPressed = () =>
          EditWishRoute(wishlistId: wish.wishlistId, wishId: wish.id)
              .push(context);
      primaryActionText = l10n.editButton;
    } else if (shouldShowContributeButton) {
      showPrimaryAction = true;
      primaryActionOnPressed =
          () => showContributionDialog(context, ref, wish: wish);
      primaryActionText =
          hasContributed ? l10n.groupGiftModify : l10n.groupGiftContribute;
    } else if (shouldShowGiveItButton || shouldShowModifyButton) {
      showPrimaryAction = true;
      primaryActionOnPressed = () => _onGiveItTap(
            context,
            ref,
            receivedQuantity: receivedQuantity,
          );
      primaryActionText =
          shouldShowGiveItButton ? l10n.iWantToGiveIt : l10n.modifyBooking;
    } else {
      showPrimaryAction = false;
      primaryActionOnPressed = null;
      primaryActionText = '';
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        // A group gift shows its progress too: the image gives up more room
        maxHeight:
            MediaQuery.sizeOf(context).height / (wish.isGroupGift ? 1.4 : 1.8) +
                bottomInset,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
          boxShadow: [consultBoxShadow],
        ),
        child: Container(
          padding: const EdgeInsets.all(padding).copyWith(
            bottom: padding + bottomInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SelectableText(
                      wish.name,
                      style: AppTextStyles.titleSmall,
                    ),
                  ),
                  const Gap(8),
                  if (linkUri != null)
                    IconButton(
                      onPressed: () => _onOpenLinkTap(context, linkUri),
                      icon: const Icon(
                        Icons.open_in_new,
                        color: AppColors.makara,
                        size: 32,
                      ),
                      iconSize: 32,
                    ),
                  // The empty heart only makes sense where it can be tapped:
                  // the owner toggles it, a friend only sees a favourite.
                  if (wish.isFavourite || canToggleFavourite)
                    _FavouriteHeart(
                      isFavourite: wish.isFavourite,
                      onChanged: canToggleFavourite
                          ? ({required isFavourite}) => _onFavouriteChanged(
                                context,
                                ref,
                                isFavourite: isFavourite,
                              )
                          : null,
                    ),
                ],
              ),
              _WishAddedBy(wish: wish),
              const Gap(4),
              if (price != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    Formatters.currency(
                      price,
                      currencyCode: wish.currency,
                      viewerCurrencyCode: viewerCurrency,
                      locale: locale,
                    ),
                    style: AppTextStyles.small,
                  ),
                ),
                if (convertedPrice != null)
                  SizedBox(
                    width: double.infinity,
                    child: Semantics(
                      label: l10n.priceConvertedApprox(convertedPrice),
                      excludeSemantics: true,
                      child: Text(
                        '≈ $convertedPrice',
                        style: AppTextStyles.smaller
                            .copyWith(color: AppColors.makara),
                      ),
                    ),
                  ),
              ],
              if (wish.isGroupGift) ...[
                const Gap(spacing),
                // Shares the room left with the description, most of it:
                // scrolls on a small screen rather than overflowing
                Flexible(
                  flex: 3,
                  child: SingleChildScrollView(
                    child: GroupGiftProgressSection(
                      wish: wish,
                      isMyWishlist: isMyWishlist,
                      onOpenPot: potUri == null
                          ? null
                          : () => _onOpenLinkTap(context, potUri),
                    ),
                  ),
                ),
              ],
              const Gap(spacing),
              SizedBox(
                width: double.infinity,
                child: Text(
                  l10n.wishDescriptionLabel,
                  style: AppTextStyles.small.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Gap(spacing),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.gainsboro,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ScrollableContentWithIndicator(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: SelectableText(
                            descriptionText,
                            style: AppTextStyles.smaller,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (showActions) ...[
                const Gap(spacing * 3),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: spacing,
                  children: [
                    if (shouldShowWithdrawButton)
                      SecondaryButton(
                        style: BaseButtonStyle.medium,
                        onPressed: () =>
                            _onWithdrawContributionTap(context, ref),
                        text: l10n.groupGiftWithdraw,
                        isStretched: true,
                      ),
                    // A member may hold a booking made before joining the
                    // wishlist: this is the only place to release it
                    if (shouldShowCancelButton)
                      SecondaryButton(
                        style: BaseButtonStyle.medium,
                        onPressed: () => _onCancelGiveItTap(context, ref),
                        text: l10n.cancelBooking,
                        isStretched: true,
                      ),
                    if (canMarkAsCompleted)
                      SecondaryButton(
                        style: BaseButtonStyle.medium,
                        onPressed: () => _onMarkAsCompletedTap(
                          context,
                          ref,
                          completedQuantity: receivedQuantity,
                        ),
                        text: l10n.markWishAsCompleted,
                        isStretched: true,
                      ),
                    if (showPrimaryAction)
                      PrimaryButton(
                        style: BaseButtonStyle.medium,
                        onPressed: primaryActionOnPressed,
                        text: primaryActionText,
                        isStretched: true,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FavouriteHeart extends StatelessWidget {
  const _FavouriteHeart({required this.isFavourite, this.onChanged});

  final bool isFavourite;

  /// Null where the heart is a plain indicator (a friend's wish).
  final FavouriteChanged? onChanged;

  @override
  Widget build(BuildContext context) {
    return OptimisticFavourite(
      isFavourite: isFavourite,
      onChanged: onChanged,
      builder: (context, {required isFavourite, required onPressed}) {
        final icon = Icon(
          isFavourite ? Icons.favorite : Icons.favorite_border,
          color: isFavourite ? AppColors.favorite : AppColors.makara,
          size: 32,
        );

        if (onPressed == null) {
          return Padding(padding: const EdgeInsets.all(8), child: icon);
        }
        // Same footprint as the indicator (32 + 2 * 8) so the title does not
        // move. Standard density: a compact one (desktop, web) would shrink
        // the padding.
        return IconButton(
          onPressed: onPressed,
          icon: icon,
          tooltip: isFavourite
              ? context.l10n.removeFromFavourites
              : context.l10n.addToFavourites,
          iconSize: 32,
          padding: const EdgeInsets.all(8),
          constraints: const BoxConstraints(),
          visualDensity: VisualDensity.standard,
        );
      },
    );
  }
}

/// "Added by Julie" on a wish of a collaborative wishlist, when another member
/// added it. Nothing otherwise, nor while the wishlist or the author's profile
/// loads.
class _WishAddedBy extends ConsumerWidget {
  const _WishAddedBy({required this.wish});

  final Wish wish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authorId = wish.createdBy;
    final wishlist =
        ref.watch(watchWishlistByIdProvider(wish.wishlistId)).value;
    if (authorId == null ||
        wishlist == null ||
        !wishlist.isCollaborative ||
        authorId == ref.watch(currentUserIdProvider)) {
      return const SizedBox.shrink();
    }

    final pseudo = authorId == wishlist.idOwner
        ? ref.watch(watchProfileByIdProvider(authorId)).value?.pseudo
        : wishlist.collaboratorOf(authorId)?.profile?.pseudo;
    if (pseudo == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        context.l10n.wishAddedBy(ref.watchDisplayName(authorId, pseudo)),
        style: AppTextStyles.smaller.copyWith(color: AppColors.makara),
      ),
    );
  }
}
