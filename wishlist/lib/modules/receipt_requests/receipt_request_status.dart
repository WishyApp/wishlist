import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/receipt_request.dart';

/// Where the current user stands on the receipt confirmation of a wish, as
/// the wish screen shows it.
sealed class ReceiptStatus {
  const ReceiptStatus();
}

/// The owner: bookers ask whether they received it.
final class OwnerAsked extends ReceiptStatus {
  const OwnerAsked(this.requests);

  /// Never empty, most recent first.
  final IList<ReceiptRequest> requests;
}

/// A booker who has not asked yet, and whose gift is not given.
final class BookerCanAsk extends ReceiptStatus {
  const BookerCanAsk(this.booking);

  final BookedWishWithDetails booking;
}

/// A booker who asked: waiting, "not yet" or received.
final class BookerAsked extends ReceiptStatus {
  const BookerAsked(this.booking, this.request);

  final BookedWishWithDetails booking;
  final ReceiptRequest request;
}

/// Null when there is nothing to show: no request about the owner's wish, a
/// booking not loaded, or a gift the owner ticked by hand without a request.
ReceiptStatus? watchReceiptStatus(
  WidgetRef ref, {
  required int wishId,
  required bool isMyWishlist,
}) {
  if (isMyWishlist) {
    final requests = ref.watch(
      pendingReceiptRequestsProvider.select(
        (requests) => [
          for (final request in requests.value ?? const <ReceiptRequest>[])
            if (request.wishId == wishId) request,
        ].lock,
      ),
    );
    return requests.isEmpty ? null : OwnerAsked(requests);
  }

  final booking = ref.watch(
    bookedWishesRealtimeProvider.select(
      (bookings) =>
          bookings.value?.where((b) => b.wish.id == wishId).firstOrNull,
    ),
  );
  // A pledge towards a group gift has no receipt request: the owner receives
  // the gift once, from everyone
  if (booking == null || booking.isContribution) {
    return null;
  }
  final request = booking.receiptRequest;
  if (request != null) {
    return BookerAsked(booking, request);
  }
  return booking.isGiven ? null : BookerCanAsk(booking);
}
