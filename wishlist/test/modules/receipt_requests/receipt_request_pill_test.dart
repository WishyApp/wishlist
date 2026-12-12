import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/modules/receipt_requests/receipt_request_pill.dart';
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
    String id = 'request-1',
    ReceiptAnswer? answer,
    DateTime? answeredAt,
    String bookerPseudo = 'Bob',
    String ownerPseudo = 'Alice',
  }) {
    return ReceiptRequest(
      id: id,
      bookerId: fakeCurrentUserId,
      wishId: wishId,
      ownerId: fakeBookedWish1.ownerId,
      bookerPseudo: bookerPseudo,
      ownerPseudo: ownerPseudo,
      requestedAt: DateTime.utc(2026, 12, 1, 9),
      answer: answer,
      answeredAt: answeredAt ?? (answer == null ? null : now),
    );
  }

  Future<void> pumpBooker(
    WidgetTester tester,
    BookedWishWithDetails booking, {
    bool enabled = true,
  }) async {
    await tester.pumpApp(
      Scaffold(
        body: Center(
          child: ReceiptRequestPill(
            wishId: booking.wish.id,
            isMyWishlist: false,
            enabled: enabled,
          ),
        ),
      ),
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

  Future<void> pumpOwner(
    WidgetTester tester,
    List<ReceiptRequest> pending,
  ) async {
    await tester.pumpApp(
      Scaffold(
        body: Center(
          child: ReceiptRequestPill(wishId: wishId, isMyWishlist: true),
        ),
      ),
      overrides: [
        clockProvider.overrideWithValue(() => now),
        pendingReceiptRequestsProvider
            .overrideWith((ref) => Stream.value(pending)),
        receiptRequestRepositoryProvider.overrideWithValue(requests),
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byType(ReceiptRequestPill));
    await tester.pumpAndSettle();
  }

  group('booker', () {
    testWidgets('offers to ask, warns in the sheet, then sends',
        (tester) async {
      await pumpBooker(tester, fakeBookedWish1);
      expect(find.text("Demander s'il a été reçu"), findsOneWidget);

      await openSheet(tester);
      expect(find.text('Ton cadeau est bien arrivé ?'), findsOneWidget);
      expect(
        find.textContaining("La demande lui dira qu'il vient de toi"),
        findsOneWidget,
      );
      verifyNever(() => requests.request(any()));

      await tester.tap(find.text('Demander une confirmation').first);
      await tester.pumpAndSettle();
      verify(() => requests.request(wishId)).called(1);
      // The sheet is closed
      expect(find.text('Ton cadeau est bien arrivé ?'), findsNothing);
    });

    testWidgets('shows nothing once the gift is given without a request',
        (tester) async {
      expect(fakeBookedWishGiven.isGiven, isTrue);
      await pumpBooker(tester, fakeBookedWishGiven);

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('shows nothing on a read-only screen', (tester) async {
      await pumpBooker(tester, fakeBookedWish1, enabled: false);

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('a waiting request can be withdrawn from the sheet',
        (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(receiptRequest: request()),
      );
      expect(find.text('Demande envoyée'), findsOneWidget);

      await openSheet(tester);
      expect(find.text('Confirmation de réception'), findsOneWidget);
      expect(find.text("Alice n'a pas encore répondu"), findsOneWidget);

      await tester.tap(find.text('Annuler la demande').first);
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
      expect(find.text('Pas encore reçu'), findsOneWidget);

      await openSheet(tester);
      expect(find.text("Alice ne l'a pas encore reçu"), findsOneWidget);
      expect(
        find.textContaining('Tu pourras redemander à partir du'),
        findsOneWidget,
      );
      expect(find.text('Redemander'), findsNothing);
    });

    testWidgets('"not yet" lets ask again after the delay', (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(
          receiptRequest: request(
            answer: ReceiptAnswer.notReceived,
            answeredAt: now.subtract(const Duration(days: 3)),
          ),
        ),
      );
      await openSheet(tester);

      await tester.tap(find.text('Redemander').first);
      await tester.pumpAndSettle();
      verify(() => requests.request(wishId)).called(1);
    });

    testWidgets('"not yet" offers nothing once ticked by hand', (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWishGiven.copyWith(
          receiptRequest: request(
            answer: ReceiptAnswer.notReceived,
            answeredAt: now.subtract(const Duration(days: 1)),
          ),
        ),
      );
      await openSheet(tester);

      expect(find.textContaining('Tu pourras redemander'), findsNothing);
      expect(find.text('Redemander'), findsNothing);
    });

    testWidgets('received: the pill and the sheet say so, nothing to do',
        (tester) async {
      await pumpBooker(
        tester,
        fakeBookedWish1.copyWith(
          receiptRequest: request(answer: ReceiptAnswer.received),
        ),
      );
      expect(find.text('Reçu par Alice'), findsOneWidget);

      await openSheet(tester);
      expect(find.text("Alice a confirmé l'avoir reçu"), findsOneWidget);
      expect(find.text('Annuler la demande'), findsNothing);
      expect(find.text('Redemander'), findsNothing);
    });
  });

  group('owner', () {
    testWidgets('shows nothing without a request on this wish', (tester) async {
      await pumpOwner(tester, const []);

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('names the booker and answers "received" from the sheet',
        (tester) async {
      await pumpOwner(tester, [request()]);
      expect(find.text("Bob : tu l'as reçu ?"), findsOneWidget);

      await openSheet(tester);
      expect(
        find.text("Bob pense t'avoir offert ce wish. Tu l'as bien reçu ?"),
        findsOneWidget,
      );
      expect(find.text('On préviendra Bob de ta réponse.'), findsOneWidget);

      await tester.tap(find.text('Oui, reçu').first);
      await tester.pumpAndSettle();
      verify(() => requests.answer('request-1', received: true)).called(1);
      expect(find.text('Oui, reçu'), findsNothing);
    });

    testWidgets('"not yet" answers not received', (tester) async {
      await pumpOwner(tester, [request()]);
      await openSheet(tester);

      await tester.tap(find.text('Pas encore').first);
      await tester.pumpAndSettle();
      verify(() => requests.answer('request-1', received: false)).called(1);
    });

    testWidgets('closes the sheet once its request is answered elsewhere',
        (tester) async {
      final pending = StreamController<List<ReceiptRequest>>();
      addTearDown(pending.close);
      await tester.pumpPushedScreen(
        Scaffold(
          body: Center(
            child: ReceiptRequestPill(wishId: wishId, isMyWishlist: true),
          ),
        ),
        overrides: [
          clockProvider.overrideWithValue(() => now),
          pendingReceiptRequestsProvider.overrideWith((ref) => pending.stream),
          receiptRequestRepositoryProvider.overrideWithValue(requests),
        ],
        settle: false,
      );
      pending.add([request()]);
      await tester.pumpAndSettle();
      await openSheet(tester);

      pending.add(const []);
      await tester.pumpAndSettle();

      expect(find.text('Oui, reçu'), findsNothing);
      // The wish screen stays
      expect(find.byType(ReceiptRequestPill), findsOneWidget);
    });

    testWidgets('a dismissed sheet answered meanwhile keeps the screen',
        (tester) async {
      final pending = StreamController<List<ReceiptRequest>>();
      addTearDown(pending.close);
      await tester.pumpPushedScreen(
        Scaffold(
          body: Center(
            child: ReceiptRequestPill(wishId: wishId, isMyWishlist: true),
          ),
        ),
        overrides: [
          clockProvider.overrideWithValue(() => now),
          pendingReceiptRequestsProvider.overrideWith((ref) => pending.stream),
          receiptRequestRepositoryProvider.overrideWithValue(requests),
        ],
        settle: false,
      );
      pending.add([request()]);
      await tester.pumpAndSettle();
      await openSheet(tester);

      // Tap on the barrier: the sheet starts closing, then the request is
      // answered from another device during the animation.
      await tester.tapAt(const Offset(20, 20));
      await tester.pump(const Duration(milliseconds: 50));
      pending.add(const []);
      await tester.pumpAndSettle();

      expect(find.text('Oui, reçu'), findsNothing);
      expect(find.byType(ReceiptRequestPill), findsOneWidget);
      expect(find.text('open'), findsNothing);
    });

    testWidgets('several bookers: a generic pill, one question each',
        (tester) async {
      await pumpOwner(tester, [
        request(),
        request(id: 'request-2', bookerPseudo: 'Carla'),
      ]);
      expect(find.text("Tu l'as reçu ?"), findsOneWidget);

      await openSheet(tester);
      expect(find.textContaining('Bob pense'), findsOneWidget);
      expect(find.textContaining('Carla pense'), findsOneWidget);
    });
  });
}
