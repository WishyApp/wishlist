import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';

/// Asks the owner of [wishId] to confirm they received the current user's
/// gift. The sheet that offers it warns first that the request tells the
/// owner who gave it.
Future<void> sendReceiptRequest(
  BuildContext context,
  WidgetRef ref, {
  required int wishId,
  String? ownerPseudo,
}) async {
  final l10n = context.l10n;
  final repository = ref.read(receiptRequestRepositoryProvider);
  // Read now: `ref` may be gone once the request is sent.
  void reloadBookings() => ref.invalidate(bookedWishesRealtimeProvider);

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
    await maybeAskPushPermission(
      context,
      ref,
      PushAskReason.receiptRequested,
      pseudo: ownerPseudo,
    );
  } catch (e, stackTrace) {
    if (context.mounted) {
      showGenericError(context, error: e, stackTrace: stackTrace);
    }
  }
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

/// Requests whose answer is on its way: a second tap waits for the first.
final _answering = <String>{};

/// The owner answers [request]: [received] records the gift as received.
/// A tap while the same request is being answered does nothing: its answer
/// would come back "no longer waiting" and hide the first one's message.
Future<void> answerReceiptRequest(
  BuildContext context,
  WidgetRef ref,
  ReceiptRequest request, {
  required bool received,
}) async {
  if (!_answering.add(request.id)) {
    return;
  }
  final l10n = context.l10n;
  final repository = ref.read(receiptRequestRepositoryProvider);
  // Before the await: the card or the sheet may be gone after it
  final pseudo = ref.readDisplayName(request.bookerId, request.bookerPseudo);
  try {
    final answered = await repository.answer(request.id, received: received);
    if (!context.mounted) {
      return;
    }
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
  } finally {
    _answering.remove(request.id);
  }
}
