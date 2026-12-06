import 'package:flutter/foundation.dart';

/// The owner's answer to a [ReceiptRequest].
enum ReceiptAnswer { received, notReceived }

/// A booker asks the owner of a wish to confirm they received it (row of
/// `receipt_requests`, written by server functions only). One per booking:
/// asking again reuses the row.
@immutable
class ReceiptRequest {
  const ReceiptRequest({
    required this.id,
    required this.bookerId,
    required this.wishId,
    required this.ownerId,
    required this.bookerPseudo,
    required this.ownerPseudo,
    required this.requestedAt,
    this.answer,
    this.answeredAt,
    this.wishName,
    this.wishlistId,
  });

  /// One row of `receipt_requests`, with its wish embedded as `wishs` when
  /// the query asked for it. Throws if a column is missing or has the wrong
  /// type.
  factory ReceiptRequest.fromRow(Map<String, dynamic> row) {
    final wish = row['wishs'] as Map<String, dynamic>?;
    final answeredAt = row['answered_at'] as String?;
    return ReceiptRequest(
      id: row['id'] as String,
      bookerId: row['booker_id'] as String,
      wishId: row['wish_id'] as int,
      ownerId: row['owner_id'] as String,
      bookerPseudo: row['booker_pseudo'] as String,
      ownerPseudo: row['owner_pseudo'] as String,
      requestedAt: DateTime.parse(row['requested_at'] as String).toUtc(),
      answer: _answerOf(row['answer'] as String?),
      answeredAt:
          answeredAt == null ? null : DateTime.parse(answeredAt).toUtc(),
      wishName: wish?['name'] as String?,
      wishlistId: wish?['wishlist_id'] as int?,
    );
  }

  /// After "not yet", how long the booker waits before asking again. Same
  /// value as `c_retry_after` in the migration 20261206173000.
  static const retryAfter = Duration(days: 3);

  static ReceiptAnswer? _answerOf(String? value) {
    return switch (value) {
      null => null,
      'received' => ReceiptAnswer.received,
      'not_received' => ReceiptAnswer.notReceived,
      _ => throw FormatException('Unknown receipt answer: $value'),
    };
  }

  final String id;
  final String bookerId;
  final int wishId;
  final String ownerId;

  /// Pseudos copied when the request was sent: the owner may not be allowed
  /// to read the booker's profile. Empty when the user had none.
  final String bookerPseudo;
  final String ownerPseudo;

  /// When the request was (last) sent.
  final DateTime requestedAt;

  /// Null while the owner has not answered.
  final ReceiptAnswer? answer;
  final DateTime? answeredAt;

  /// From the embedded wish, when the query asked for it (the owner's pending
  /// requests).
  final String? wishName;
  final int? wishlistId;

  bool get isPending => answer == null;

  bool get isReceived => answer == ReceiptAnswer.received;

  bool get isNotReceived => answer == ReceiptAnswer.notReceived;

  /// When the booker may ask again after "not yet", null otherwise.
  DateTime? get canAskAgainAt {
    final answeredAt = this.answeredAt;
    return isNotReceived && answeredAt != null
        ? answeredAt.add(retryAfter)
        : null;
  }

  @override
  bool operator ==(Object other) =>
      other is ReceiptRequest &&
      other.id == id &&
      other.bookerId == bookerId &&
      other.wishId == wishId &&
      other.ownerId == ownerId &&
      other.bookerPseudo == bookerPseudo &&
      other.ownerPseudo == ownerPseudo &&
      other.requestedAt == requestedAt &&
      other.answer == answer &&
      other.answeredAt == answeredAt &&
      other.wishName == wishName &&
      other.wishlistId == wishlistId;

  @override
  int get hashCode => Object.hash(
        id,
        bookerId,
        wishId,
        ownerId,
        bookerPseudo,
        ownerPseudo,
        requestedAt,
        answer,
        answeredAt,
        wishName,
        wishlistId,
      );
}
