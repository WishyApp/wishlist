import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_actions.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

/// On the screen of a wish the current user booked: ask its owner to confirm
/// they received it, then follow the request (waiting, answered). Nothing
/// while the booking is not loaded, or once the gift is given without a
/// request (the owner ticked it by hand).
class BookerReceiptRequestSection extends ConsumerWidget {
  const BookerReceiptRequestSection({
    super.key,
    required this.wishId,
    this.bottomSpacing = 0,
  });

  final int wishId;

  /// Space below the section, only when it shows something.
  final double bottomSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = ref.watch(
      bookedWishesRealtimeProvider.select(
        (bookings) =>
            bookings.valueOrNull?.where((b) => b.wish.id == wishId).firstOrNull,
      ),
    );
    if (booking == null) {
      return const SizedBox.shrink();
    }
    final request = booking.receiptRequest;
    if (request == null && booking.isGiven) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: request == null
          ? _sendButton(context, ref, booking)
          : _BookerRequestStatus(booking: booking, request: request),
    );
  }

  Widget _sendButton(
    BuildContext context,
    WidgetRef ref,
    BookedWishWithDetails booking,
  ) {
    return SecondaryButton(
      style: BaseButtonStyle.medium,
      onPressed: () => sendReceiptRequest(
        context,
        ref,
        wishId: wishId,
        ownerPseudo: booking.ownerPseudo,
      ),
      text: context.l10n.receiptRequestSendButton,
      isStretched: true,
    );
  }
}

class _BookerRequestStatus extends ConsumerWidget {
  const _BookerRequestStatus({required this.booking, required this.request});

  final BookedWishWithDetails booking;
  final ReceiptRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dateFormat =
        DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final pseudo = request.ownerPseudo;

    final IconData icon;
    final Color iconColor;
    final String status;
    String? detail;
    String? actionLabel;
    VoidCallback? onAction;

    switch (request.answer) {
      case null:
        icon = Icons.schedule;
        iconColor = AppColors.makara;
        status = l10n.receiptRequestPendingStatus(
          dateFormat.format(request.requestedAt.toLocal()),
        );
        actionLabel = l10n.receiptRequestCancelButton;
        onAction =
            () => cancelReceiptRequest(context, ref, wishId: request.wishId);
      case ReceiptAnswer.received:
        icon = Icons.check_circle;
        iconColor = AppColors.green;
        status = pseudo.isEmpty
            ? l10n.receiptRequestReceivedStatusNoPseudo
            : l10n.receiptRequestReceivedStatus(pseudo);
      case ReceiptAnswer.notReceived:
        icon = Icons.info_outline;
        iconColor = AppColors.makara;
        status = pseudo.isEmpty
            ? l10n.receiptRequestNotYetStatusNoPseudo
            : l10n.receiptRequestNotYetStatus(pseudo);
        final askAgainAt = request.canAskAgainAt;
        final now = ref.watch(clockProvider)();
        if (booking.isGiven) {
          // The owner ticked it by hand since: nothing more to ask.
        } else if (askAgainAt == null || !now.isBefore(askAgainAt)) {
          actionLabel = l10n.receiptRequestAskAgainButton;
          onAction = () => sendReceiptRequest(
                context,
                ref,
                wishId: request.wishId,
                ownerPseudo: pseudo,
                // They were warned the first time
                confirm: false,
              );
        } else {
          detail = l10n.receiptRequestAskAgainOn(
            dateFormat.format(askAgainAt.toLocal()),
          );
        }
    }

    return _StatusBox(
      icon: icon,
      iconColor: iconColor,
      text: status,
      detail: detail,
      actions: [
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel,
              style: AppTextStyles.smaller.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.darkOrange,
              ),
            ),
          ),
      ],
    );
  }
}

/// On the screen of one of the current user's wishes: the requests waiting
/// for their answer, each with "received" and "not yet".
class OwnerReceiptRequestsSection extends ConsumerWidget {
  const OwnerReceiptRequestsSection({
    super.key,
    required this.wishId,
    this.bottomSpacing = 0,
  });

  final int wishId;

  /// Space below the section, only when it shows something.
  final double bottomSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final requests = ref.watch(
      pendingReceiptRequestsProvider.select(
        (requests) => [
          for (final request
              in requests.valueOrNull ?? const <ReceiptRequest>[])
            if (request.wishId == wishId) request,
        ],
      ),
    );
    if (requests.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (final request in requests)
            _StatusBox(
              icon: Icons.card_giftcard,
              iconColor: AppColors.primary,
              text: request.bookerPseudo.isEmpty
                  ? l10n.receiptRequestOwnerQuestionNoPseudo
                  : l10n.receiptRequestOwnerQuestion(request.bookerPseudo),
              actions: [
                TextButton(
                  onPressed: () => answerReceiptRequest(
                    context,
                    ref,
                    request,
                    received: false,
                  ),
                  child: Text(
                    l10n.receiptRequestAnswerNotYet,
                    style: AppTextStyles.smaller.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.makara,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => answerReceiptRequest(
                    context,
                    ref,
                    request,
                    received: true,
                  ),
                  child: Text(
                    l10n.receiptRequestAnswerReceived,
                    style: AppTextStyles.smaller.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkOrange,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A rounded box with an icon, a text, an optional detail and text buttons
/// aligned to the end.
class _StatusBox extends StatelessWidget {
  const _StatusBox({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.detail,
    this.actions = const [],
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final String? detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, 12, 12, actions.isEmpty ? 12 : 4),
      decoration: BoxDecoration(
        color: AppColors.gainsboro,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: iconColor),
              const Gap(8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: AppTextStyles.smaller.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGrey,
                      ),
                    ),
                    if (detail case final detail?) ...[
                      const Gap(2),
                      Text(
                        detail,
                        style: AppTextStyles.tiny.copyWith(
                          color: AppColors.makara,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(children: actions),
            ),
        ],
      ),
    );
  }
}
