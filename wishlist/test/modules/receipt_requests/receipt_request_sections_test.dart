import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_sections.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/receipt_request.dart';

import '../../fixtures/fake_data.dart';
import '../../pump_app.dart';

class MockReceiptRequestRepository extends Mock
    implements ReceiptRequestRepository {}

void main() {
  final now = DateTime.utc(2026, 12, 6, 12);
  final wishId = fakeBookedWish1.wish.id;
  late MockReceiptRequestRepository requests;

  setUp(() {
    requests = MockReceiptRequestRepository();
    when(() => requests.request(any())).thenAnswer((_) async {});
    when(() => requests.cancel(any())).thenAnswer((_) async {});
    when(
      () => requests.answer(any(), received: any(named: 'received')),
    ).thenAnswer((_) async => true);
  });

  ReceiptRequest request({
    ReceiptAnswer? answer,
    DateTime? answeredAt,
    String bookerPseudo = 'Bob',
  }) {
    return ReceiptRequest(
      id: 'request-1',
      bookerId: fakeCurrentUserId,
      wishId: wishId,
      ownerId: fakeBookedWish1.ownerId,
      bookerPseudo: bookerPseudo,
      ownerPseudo: 'Alice',
      requestedAt: DateTime.utc(2026, 12, 1, 9),
      answer: answer,
      answeredAt: answeredAt ?? (answer == null ? null : now),
    );
  }

  Future<void> pumpBooker(
    WidgetTester tester,
    BookedWishWithDetails booking,
  ) async {
    await tester.pumpApp(
      Scaffold(body: BookerReceiptRequestSection(wishId: booking.wish.id)),
      overrides: [
        clockProvider.overrideWithValue(() => now),
        bookedWishesRealtimeProvider.overrideWith(
          (ref) => Stream.value([booking].toIList()),
        ),
        receiptRequestRepositoryProvider.overrideWithValue(requests),
      ],
    );
    await tester.pumpAndSettle();
  }

  group('BookerReceiptRequestSection', () {
    testWidgets('offers to ask, warns, then sends', (tester) async {
      await pumpBooker(tester, fakeBookedWish1);

      await tester.tap(find.text("Demander s'il a été reçu").first);
      await tester.pumpAndSettle();
      expect(find.text('Demander une confirmation ?'), findsOneWidget);
      expect(
        find.textContaining("La demande lui dira qu'il vient de toi"),
        findsOneWidget,
      );
      verifyNever(() => requests.request(any()));

      await tester.tap(find.text('OK').first);
      await tester.pumpAndSettle();
      verify(() => requests.request(wishId)).called(1);
    });

    testWidgets('offers nothing once the gift is given', (tester) async {
      expect(fakeBookedWishGiven.isGiven, isTrue);
      await pumpBooker(tester, fakeBookedWishGiven);

      expect(find.byType(TextButton), findsNothing);
      expect(find.text("Demander s'il a été reçu"), findsNothing);
    });

    testWidgets('a waiting request can be withdrawn', (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(receiptRequest: request()),
      );

      expect(find.textContaining('Confirmation demandée le'), findsOneWidget);
      await tester.tap(find.text('Annuler la demande'));
      await tester.pumpAndSettle();
      verify(() => requests.cancel(wishId)).called(1);
    });

    testWidgets('"not yet" waits before asking again', (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(
          receiptRequest: request(
            answer: ReceiptAnswer.notReceived,
            answeredAt: now.subtract(const Duration(days: 1)),
          ),
        ),
      );

      expect(find.text("Alice ne l'a pas encore reçu"), findsOneWidget);
      expect(
        find.textContaining('Tu pourras redemander à partir du'),
        findsOneWidget,
      );
      expect(find.text('Redemander'), findsNothing);
    });

    testWidgets('"not yet" lets ask again after the delay, without dialog',
        (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(
          receiptRequest: request(
            answer: ReceiptAnswer.notReceived,
            answeredAt: now.subtract(const Duration(days: 3)),
          ),
        ),
      );

      await tester.tap(find.text('Redemander'));
      await tester.pumpAndSettle();
      expect(find.text('Demander une confirmation ?'), findsNothing);
      verify(() => requests.request(wishId)).called(1);
    });

    testWidgets('a confirmed gift says so', (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(
          receiptRequest: request(answer: ReceiptAnswer.received),
        ),
      );

      expect(find.text("Alice a confirmé l'avoir reçu"), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });
  });

  group('OwnerReceiptRequestsSection', () {
    Future<void> pumpOwner(
      WidgetTester tester,
      List<ReceiptRequest> pending,
    ) async {
      await tester.pumpApp(
        Scaffold(body: OwnerReceiptRequestsSection(wishId: wishId)),
        overrides: [
          pendingReceiptRequestsProvider.overrideWith(
            (ref) => Stream.value(pending),
          ),
          receiptRequestRepositoryProvider.overrideWithValue(requests),
        ],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('asks about each waiting request of the wish', (tester) async {
      await pumpOwner(tester, [request()]);

      expect(
        find.text("Bob pense t'avoir offert ce wish. Tu l'as bien reçu ?"),
        findsOneWidget,
      );
      await tester.tap(find.text('Oui, reçu'));
      await tester.pumpAndSettle();
      verify(() => requests.answer('request-1', received: true)).called(1);
    });

    testWidgets('"Pas encore" answers not received', (tester) async {
      await pumpOwner(tester, [request(bookerPseudo: '')]);

      expect(
        find.text(
          "Quelqu'un pense t'avoir offert ce wish. Tu l'as bien reçu ?",
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Pas encore'));
      await tester.pumpAndSettle();
      verify(() => requests.answer('request-1', received: false)).called(1);
    });

    testWidgets('shows nothing without a request on this wish', (tester) async {
      final other = ReceiptRequest(
        id: 'other',
        bookerId: fakeCurrentUserId,
        wishId: wishId + 1,
        ownerId: fakeBookedWish1.ownerId,
        bookerPseudo: 'Bob',
        ownerPseudo: 'Alice',
        requestedAt: now,
      );
      await pumpOwner(tester, [other]);

      expect(find.byType(TextButton), findsNothing);
    });
  });
}
