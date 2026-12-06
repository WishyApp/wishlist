import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/models/receipt_request.dart';

void main() {
  const row = {
    'id': 'request-1',
    'booker_id': 'booker',
    'wish_id': 7,
    'owner_id': 'owner',
    'booker_pseudo': 'Bob',
    'owner_pseudo': 'Lea',
    'requested_at': '2026-12-01T10:00:00+01:00',
    'answer': null,
    'answered_at': null,
  };

  /// [row] with [changes]: a function, not a literal passed to the
  /// constructor, so that the keys of [row] can be replaced.
  Map<String, dynamic> rowWith(Map<String, dynamic> changes) =>
      {...row, ...changes};

  group('ReceiptRequest.fromRow', () {
    test('reads a waiting request, times in UTC', () {
      final request = ReceiptRequest.fromRow(row);

      expect(request.id, 'request-1');
      expect(request.bookerId, 'booker');
      expect(request.wishId, 7);
      expect(request.ownerId, 'owner');
      expect(request.bookerPseudo, 'Bob');
      expect(request.ownerPseudo, 'Lea');
      expect(request.requestedAt, DateTime.utc(2026, 12, 1, 9));
      expect(request.requestedAt.isUtc, isTrue);
      expect(request.isPending, isTrue);
      expect(request.answeredAt, isNull);
      expect(request.wishName, isNull);
      expect(request.wishlistId, isNull);
    });

    test('reads the answers', () {
      final received = ReceiptRequest.fromRow(
        rowWith({
          'answer': 'received',
          'answered_at': '2026-12-02T09:00:00Z',
        }),
      );
      final notReceived = ReceiptRequest.fromRow(
        rowWith({
          'answer': 'not_received',
          'answered_at': '2026-12-02T09:00:00Z',
        }),
      );

      expect(received.answer, ReceiptAnswer.received);
      expect(received.isReceived, isTrue);
      expect(received.answeredAt, DateTime.utc(2026, 12, 2, 9));
      expect(notReceived.answer, ReceiptAnswer.notReceived);
      expect(notReceived.isNotReceived, isTrue);
    });

    test('reads the embedded wish', () {
      final request = ReceiptRequest.fromRow(
        rowWith({
          'wishs': {'name': 'Lamp', 'wishlist_id': 3},
        }),
      );

      expect(request.wishName, 'Lamp');
      expect(request.wishlistId, 3);
    });

    test('refuses an unknown answer', () {
      expect(
        () => ReceiptRequest.fromRow(
          rowWith({
            'answer': 'maybe',
            'answered_at': '2026-12-02T09:00:00Z',
          }),
        ),
        throwsFormatException,
      );
    });
  });

  group('canAskAgainAt', () {
    test('three days after "not yet"', () {
      final request = ReceiptRequest.fromRow(
        rowWith({
          'answer': 'not_received',
          'answered_at': '2026-12-02T09:00:00Z',
        }),
      );

      expect(request.canAskAgainAt, DateTime.utc(2026, 12, 5, 9));
    });

    test('none while waiting or once received', () {
      expect(ReceiptRequest.fromRow(row).canAskAgainAt, isNull);
      expect(
        ReceiptRequest.fromRow(
          rowWith({
            'answer': 'received',
            'answered_at': '2026-12-02T09:00:00Z',
          }),
        ).canAskAgainAt,
        isNull,
      );
    });
  });
}
