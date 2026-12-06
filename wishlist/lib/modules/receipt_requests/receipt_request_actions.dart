import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/dialogs/confirm_dialog.dart';

/// Asks the owner of [wishId] to confirm they received the current user's
/// gift. The first time, a dialog warns that the request tells the owner who
/// gave it ([confirm] false skips it, when asking again after "not yet").
Future<void> sendReceiptRequest(
  BuildContext context,
  WidgetRef ref, {
  required int wishId,
  required String ownerPseudo,
  bool confirm = true,
}) async {
  final l10n = context.l10n;
  final repository = ref.read(receiptRequestRepositoryProvider);
  // Read now: `ref` may be gone once the request is sent.
  void reloadBookings() => ref.invalidate(bookedWishesRealtimeProvider);

  Future<void> send() async {
    try {
      await repository.request(wishId);
      if (!context.mounted) {
        return;
      }
      // The bookings carry the request: reload them even if Realtime is down.
      reloadBookings();
      showAppSnackBar(
        context,
        l10n.receiptRequestSent,
        type: SnackBarType.success,
      );
    } catch (e, stackTrace) {
      if (context.mounted) {
        showGenericError(context, error: e, stackTrace: stackTrace);
      }
    }
  }

  if (!confirm) {
    return send();
  }
  await showConfirmDialog(
    context,
    title: l10n.receiptRequestSendDialogTitle,
    explanation: ownerPseudo.isEmpty
        ? l10n.receiptRequestSendDialogExplanationNoPseudo
        : l10n.receiptRequestSendDialogExplanation(ownerPseudo),
    onConfirm: send,
  );
}

/// Withdraws the current user's request on [wishId] while it waits.
Future<void> cancelReceiptRequest(
  BuildContext context,
  WidgetRef ref, {
  required int wishId,
}) async {
  final repository = ref.read(receiptRequestRepositoryProvider);
  void reloadBookings() => ref.invalidate(bookedWishesRealtimeProvider);
  try {
    await repository.cancel(wishId);
    if (context.mounted) {
      reloadBookings();
    }
  } catch (e, stackTrace) {
    if (context.mounted) {
      showGenericError(context, error: e, stackTrace: stackTrace);
    }
  }
}

/// The owner answers [request]: [received] records the gift as received.
Future<void> answerReceiptRequest(
  BuildContext context,
  WidgetRef ref,
  ReceiptRequest request, {
  required bool received,
}) async {
  final l10n = context.l10n;
  final repository = ref.read(receiptRequestRepositoryProvider);
  try {
    final answered = await repository.answer(request.id, received: received);
    if (!context.mounted) {
      return;
    }
    final pseudo = request.bookerPseudo;
    showAppSnackBar(
      context,
      !answered
          ? l10n.receiptRequestNoLongerWaiting
          : pseudo.isEmpty
              ? l10n.receiptRequestAnsweredNoPseudo
              : l10n.receiptRequestAnswered(pseudo),
      type: SnackBarType.success,
    );
  } catch (e, stackTrace) {
    if (context.mounted) {
      showGenericError(context, error: e, stackTrace: stackTrace);
    }
  }
}
