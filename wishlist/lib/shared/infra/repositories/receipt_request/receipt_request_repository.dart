import 'package:wishlist/shared/models/receipt_request.dart';

/// Requests asking the owner of a wish to confirm they received it
/// (`receipt_requests`). The booker sees their own requests through their
/// bookings (`BookedWishWithDetails.receiptRequest`); this repository gives
/// the owner's side and sends the changes, all through server functions.
abstract class ReceiptRequestRepository {
  /// Requests about the current user's wishes still waiting for an answer,
  /// most recent first, with the name of the wish. Reloaded on every change
  /// of their rows, and after each (re)subscription of the Realtime channel.
  Stream<List<ReceiptRequest>> watchPendingForOwner();

  /// Asks the owner of [wishId] to confirm they received the current user's
  /// gift. Sending again while a request waits changes nothing.
  Future<void> request(int wishId);

  /// Withdraws the current user's request on [wishId] while it waits.
  Future<void> cancel(int wishId);

  /// The owner answers the request [id]. Returns false when there was
  /// nothing to answer any more (withdrawn, or answered from another device).
  /// Reloads the pending stream either way.
  Future<bool> answer(String id, {required bool received});

  /// Releases the Realtime channel and the streams.
  Future<void> dispose();
}
