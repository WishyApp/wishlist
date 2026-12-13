import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_actions.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_status.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';

/// The receipt confirmation of [wishId]: the owner answers the bookers, a
/// booker asks, follows or withdraws their request.
///
/// The actions run on [context] and [ref] once the sheet is closed: they
/// belong to a widget that outlives the sheet (the pill of the wish screen).
Future<void> showReceiptRequestSheet(
  BuildContext context,
  WidgetRef ref, {
  required int wishId,
  required bool isMyWishlist,
}) {
  return showAppBottomSheet(
    context,
    expandToFillHeight: false,
    body: _ReceiptRequestSheet(
      hostContext: context,
      hostRef: ref,
      wishId: wishId,
      isMyWishlist: isMyWishlist,
    ),
  );
}

class _ReceiptRequestSheet extends ConsumerStatefulWidget {
  const _ReceiptRequestSheet({
    required this.hostContext,
    required this.hostRef,
    required this.wishId,
    required this.isMyWishlist,
  });

  final BuildContext hostContext;
  final WidgetRef hostRef;
  final int wishId;
  final bool isMyWishlist;

  @override
  ConsumerState<_ReceiptRequestSheet> createState() =>
      _ReceiptRequestSheetState();
}

class _ReceiptRequestSheetState extends ConsumerState<_ReceiptRequestSheet> {
  var _isClosing = false;

  void _close() {
    if (_isClosing) {
      return;
    }
    _isClosing = true;
    Navigator.of(context).pop();
  }

  /// Closes the sheet, then runs [action] on the host: its snackbar shows on
  /// the wish screen.
  void _run(Future<void> Function(BuildContext, WidgetRef) action) {
    if (_isClosing) {
      return;
    }
    _close();
    if (widget.hostContext.mounted) {
      action(widget.hostContext, widget.hostRef);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = watchReceiptStatus(
      ref,
      wishId: widget.wishId,
      isMyWishlist: widget.isMyWishlist,
    );
    if (status == null) {
      // Answered or withdrawn elsewhere (another device, the home card).
      // Only while the sheet is the top route: once it is being dismissed,
      // a pop would close the wish screen behind it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          _close();
        }
      });
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (status) {
          OwnerAsked(:final requests) => [
              for (final (index, request) in requests.indexed) ...[
                if (index > 0) ...[
                  const Gap(16),
                  const Divider(color: AppColors.pastelGray),
                  const Gap(16),
                ],
                ..._ownerQuestion(context, request),
              ],
            ],
          BookerCanAsk(:final booking) => _askOffer(
              context,
              ownerPseudo:
                  ref.watchDisplayName(booking.ownerId, booking.ownerPseudo),
            ),
          BookerAsked(:final booking, :final request) =>
            _requestFollowUp(context, request, isGiven: booking.isGiven),
        },
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime date) =>
      DateFormat.yMMMd(Localizations.localeOf(context).toString())
          .format(date.toLocal());

  List<Widget> _ownerQuestion(BuildContext context, ReceiptRequest request) {
    final l10n = context.l10n;
    final pseudo = ref.watchDisplayName(request.bookerId, request.bookerPseudo);
    return [
      Text(
        pseudo.isEmpty
            ? l10n.receiptRequestOwnerQuestionNoPseudo
            : l10n.receiptRequestOwnerQuestion(pseudo),
        style: AppTextStyles.titleSmall,
      ),
      const Gap(8),
      Text(
        pseudo.isEmpty
            ? l10n.receiptSheetOwnerBodyNoPseudo
            : l10n.receiptSheetOwnerBody(pseudo),
        style: AppTextStyles.small.copyWith(color: AppColors.makara),
      ),
      const Gap(12),
      _Step(
        icon: Icons.schedule,
        iconColor: AppColors.makara,
        text: l10n.receiptSheetRequestedOn(
          _formatDate(context, request.requestedAt),
        ),
      ),
      const Gap(24),
      PrimaryButton(
        style: BaseButtonStyle.medium,
        text: l10n.receiptRequestAnswerReceived,
        onPressed: () => _run(
          (context, ref) =>
              answerReceiptRequest(context, ref, request, received: true),
        ),
        isStretched: true,
      ),
      const Gap(8),
      SecondaryButton(
        style: BaseButtonStyle.medium,
        text: l10n.receiptRequestAnswerNotYet,
        onPressed: () => _run(
          (context, ref) =>
              answerReceiptRequest(context, ref, request, received: false),
        ),
        isStretched: true,
      ),
    ];
  }

  List<Widget> _askOffer(BuildContext context, {required String ownerPseudo}) {
    final l10n = context.l10n;
    return [
      Text(l10n.receiptSheetAskTitle, style: AppTextStyles.titleSmall),
      const Gap(8),
      Text(
        ownerPseudo.isEmpty
            ? l10n.receiptSheetAskExplanationNoPseudo
            : l10n.receiptSheetAskExplanation(ownerPseudo),
        style: AppTextStyles.small.copyWith(color: AppColors.makara),
      ),
      const Gap(24),
      PrimaryButton(
        style: BaseButtonStyle.medium,
        text: l10n.receiptSheetAskButton,
        onPressed: () => _run(
          (context, ref) => sendReceiptRequest(
            context,
            ref,
            wishId: widget.wishId,
            ownerPseudo: ownerPseudo,
          ),
        ),
        isStretched: true,
      ),
    ];
  }

  List<Widget> _requestFollowUp(
    BuildContext context,
    ReceiptRequest request, {
    required bool isGiven,
  }) {
    final l10n = context.l10n;
    final pseudo = ref.watchDisplayName(request.ownerId, request.ownerPseudo);

    final _Step answerStep;
    Widget? action;
    switch (request.answer) {
      case null:
        answerStep = _Step(
          icon: Icons.schedule,
          iconColor: AppColors.makara,
          text: pseudo.isEmpty
              ? l10n.receiptSheetWaitingNoPseudo
              : l10n.receiptSheetWaiting(pseudo),
        );
        action = SecondaryButton(
          style: BaseButtonStyle.medium,
          text: l10n.receiptRequestCancelButton,
          onPressed: () => _run(
            (context, ref) =>
                cancelReceiptRequest(context, ref, wishId: request.wishId),
          ),
          isStretched: true,
        );
      case ReceiptAnswer.notReceived:
        final askAgainAt = request.canAskAgainAt;
        final now = ref.watch(clockProvider)();
        final waitUntil =
            askAgainAt != null && now.isBefore(askAgainAt) ? askAgainAt : null;
        answerStep = _Step(
          icon: Icons.hourglass_bottom,
          iconColor: AppColors.makara,
          text: pseudo.isEmpty
              ? l10n.receiptRequestNotYetStatusNoPseudo
              : l10n.receiptRequestNotYetStatus(pseudo),
          // Ticked by hand since: nothing more to ask
          detail: isGiven || waitUntil == null
              ? null
              : l10n.receiptRequestAskAgainOn(_formatDate(context, waitUntil)),
        );
        if (!isGiven && waitUntil == null) {
          action = PrimaryButton(
            style: BaseButtonStyle.medium,
            text: l10n.receiptRequestAskAgainButton,
            onPressed: () => _run(
              (context, ref) => sendReceiptRequest(
                context,
                ref,
                wishId: request.wishId,
                ownerPseudo: pseudo,
              ),
            ),
            isStretched: true,
          );
        }
      case ReceiptAnswer.received:
        final answeredAt = request.answeredAt;
        answerStep = _Step(
          icon: Icons.check_circle,
          iconColor: AppColors.green,
          text: pseudo.isEmpty
              ? l10n.receiptRequestReceivedStatusNoPseudo
              : l10n.receiptRequestReceivedStatus(pseudo),
          detail: answeredAt == null
              ? null
              : l10n.receiptSheetOnDate(_formatDate(context, answeredAt)),
        );
    }

    return [
      Text(l10n.receiptSheetTitle, style: AppTextStyles.titleSmall),
      const Gap(16),
      _Step(
        icon: Icons.check_circle,
        iconColor: AppColors.green,
        text: l10n.receiptRequestSent,
        detail: l10n.receiptSheetOnDate(
          _formatDate(context, request.requestedAt),
        ),
      ),
      const Gap(12),
      answerStep,
      if (action != null) ...[
        const Gap(24),
        action,
      ],
    ];
  }
}

/// One line of the follow-up: an icon, a text and an optional detail.
class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.detail,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: iconColor),
        const Gap(10),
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
              if (detail case final detail?)
                Text(
                  detail,
                  style: AppTextStyles.tiny.copyWith(color: AppColors.makara),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
