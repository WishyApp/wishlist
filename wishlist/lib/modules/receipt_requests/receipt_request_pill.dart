import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_sheet.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_status.dart';
import 'package:wishlist/modules/wishs/view/widgets/consult_box_shadow.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';

/// Next to the back button of the wish screen: the receipt confirmation of
/// the wish, which opens its sheet. Orange when the owner has a question to
/// answer, neutral for the booker. Nothing when there is nothing to say.
///
/// Keep it in the tree even when it shows nothing: the sheet runs its actions
/// on its context and ref, which must outlive the sheet.
class ReceiptRequestPill extends ConsumerWidget {
  const ReceiptRequestPill({
    super.key,
    required this.wishId,
    required this.isMyWishlist,
    this.enabled = true,
    this.trailingWidth = 0,
  });

  final int wishId;
  final bool isMyWishlist;

  /// False on read-only screens, and while the owner of the wish is unknown.
  final bool enabled;

  /// Width taken by the elements after the pill in its row (copy button).
  final double trailingWidth;

  /// Leaves room for the back button on the left of the row (16 + 48, then a
  /// gap of 8, as between the pill and the copy button) and for the padding of
  /// 16 on its right.
  static const double _reservedWidth = 88;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) {
      return const SizedBox.shrink();
    }
    final status = watchReceiptStatus(
      ref,
      wishId: wishId,
      isMyWishlist: isMyWishlist,
    );
    if (status == null) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final (IconData icon, Color iconColor, String text) = switch (status) {
      OwnerAsked(:final requests) => (
          Icons.card_giftcard,
          Colors.white,
          switch (requests.length == 1
              ? ref.watchDisplayName(
                  requests.single.bookerId,
                  requests.single.bookerPseudo,
                )
              : '') {
            '' => l10n.receiptPillOwnerGeneric,
            final name => l10n.receiptPillOwner(name),
          },
        ),
      BookerCanAsk() => (
          Icons.card_giftcard,
          AppColors.makara,
          l10n.receiptRequestSendButton,
        ),
      BookerAsked(:final request) => switch (request.answer) {
          null => (Icons.schedule, AppColors.makara, l10n.receiptPillPending),
          ReceiptAnswer.notReceived => (
              Icons.hourglass_bottom,
              AppColors.makara,
              l10n.receiptPillNotYet,
            ),
          ReceiptAnswer.received => (
              Icons.check_circle,
              AppColors.green,
              switch (ref.watchDisplayName(
                request.ownerId,
                request.ownerPseudo,
              )) {
                '' => l10n.receiptPillReceivedNoPseudo,
                final name => l10n.receiptPillReceived(name),
              },
            ),
        },
    };
    final isQuestion = status is OwnerAsked;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth:
            MediaQuery.sizeOf(context).width - _reservedWidth - trailingWidth,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [consultBoxShadow],
        ),
        child: Material(
          color: isQuestion ? AppColors.primary : AppColors.background,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => showReceiptRequestSheet(
              context,
              ref,
              wishId: wishId,
              isMyWishlist: isMyWishlist,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 10, isQuestion ? 8 : 14, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: iconColor),
                  const Gap(8),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.smaller.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isQuestion ? Colors.white : AppColors.darkGrey,
                      ),
                    ),
                  ),
                  if (isQuestion) ...[
                    const Gap(4),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: Colors.white,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
