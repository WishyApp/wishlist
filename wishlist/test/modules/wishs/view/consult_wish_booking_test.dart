import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/shared/infra/booked_wishes_realtime_provider.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

void main() {
  final friendWishlist = Wishlist(
    id: 1,
    createdAt: fakeCreatedAt,
    name: 'Anniversaire',
    idOwner: fakeFriendUserId1,
    color: fakeColorBlue,
    endDate: DateTime(2024, 6, 15),
    canOwnerSeeTakenWish: true,
    order: 0,
    updatedBy: fakeFriendUserId1,
    updatedAt: fakeUpdatedAt,
  );

  CompletedWishWithDetails received(Wish wish, int quantity) =>
      CompletedWishWithDetails(
        wish: wish,
        fromWishlistId: wish.wishlistId,
        fromWishlistName: friendWishlist.name,
        ownerPseudo: 'Alice',
        ownerId: fakeFriendUserId1,
        completedAt: fakeCreatedAt,
        quantity: quantity,
      );

  Future<void> pumpFriendView(
    WidgetTester tester, {
    required Wish wish,
    required int receivedQuantity,
    WishQuantityDisplay quantityDisplay = WishQuantityDisplay.total,
    List<Override> extraOverrides = const [],
  }) async {
    await tester.pumpApp(
      ConsultWishScreen(
        wishIds: const [1],
        initialIndex: 0,
        quantityDisplay: quantityDisplay,
      ),
      overrides: wishScreenOverrides(
        wishId: wish.id,
        wishlistId: wish.wishlistId,
        wish: wish,
        wishlist: friendWishlist,
        receipts: () => Stream.value(
          (receivedQuantity > 0
                  ? [received(wish, receivedQuantity)]
                  : <CompletedWishWithDetails>[])
              .toIList(),
        ),
      )..addAll(extraOverrides),
    );
    await tester.pumpAndSettle();
  }

  String giveItLabel(WidgetTester tester) =>
      tester.element(find.byType(ConsultWishScreen)).l10n.iWantToGiveIt;

  testWidgets('shows the give button while a quantity is still pending',
      (tester) async {
    await pumpFriendView(
      tester,
      wish: fakeWish1.copyWith(quantity: 2),
      receivedQuantity: 1,
    );

    expect(find.text(giveItLabel(tester)), findsWidgets);
  });

  testWidgets('hides the give button when the wish is fully received',
      (tester) async {
    await pumpFriendView(
      tester,
      wish: fakeWish1.copyWith(quantity: 2),
      receivedQuantity: 2,
    );

    expect(find.text(giveItLabel(tester)), findsNothing);
  });

  testWidgets('shows the give button when the received item was booked',
      (tester) async {
    // Quantité 2, 1 réservé et 1 reçu : 2 - max(1, 1) = 1 encore à offrir.
    final wish = fakeWish1.copyWith(
      quantity: 2,
      takenByUser:
          [fakeWishTakenByUser.copyWith(wishId: fakeWish1.id)].toIList(),
    );
    await pumpFriendView(tester, wish: wish, receivedQuantity: 1);

    expect(find.text(giveItLabel(tester)), findsWidgets);
  });

  testWidgets('hides the give button when received covers the quantity',
      (tester) async {
    final wish = fakeWish1.copyWith(
      quantity: 1,
      takenByUser:
          [fakeWishTakenByUser.copyWith(wishId: fakeWish1.id)].toIList(),
    );
    await pumpFriendView(tester, wish: wish, receivedQuantity: 1);

    expect(find.text(giveItLabel(tester)), findsNothing);
  });

  testWidgets('pending quantity counts what the owner received',
      (tester) async {
    // Quantité 4, 1 réservé, 2 reçus par le propriétaire : 4 - max(1, 2) = 2.
    final wish = fakeWish1.copyWith(
      quantity: 4,
      takenByUser:
          [fakeWishTakenByUser.copyWith(wishId: fakeWish1.id)].toIList(),
    );
    await pumpFriendView(
      tester,
      wish: wish,
      receivedQuantity: 2,
      quantityDisplay: WishQuantityDisplay.pending,
    );

    expect(find.text('x2'), findsOneWidget);
  });

  group('cancel and modify booking', () {
    String cancelLabel(WidgetTester tester) =>
        tester.element(find.byType(ConsultWishScreen)).l10n.cancelBooking;
    String modifyLabel(WidgetTester tester) =>
        tester.element(find.byType(ConsultWishScreen)).l10n.modifyBooking;

    Wish bookedByMeAndAlice({required int quantity}) => fakeWish1.copyWith(
          quantity: quantity,
          takenByUser: [
            fakeWishTakenByUser.copyWith(
              wishId: fakeWish1.id,
              userId: fakeCurrentUserId,
              userPseudo: 'Me',
            ),
            fakeWishTakenByUser.copyWith(wishId: fakeWish1.id),
          ].toIList(),
        );

    testWidgets('are offered while the gift is not given', (tester) async {
      await pumpFriendView(
        tester,
        wish: bookedByMeAndAlice(quantity: 2),
        receivedQuantity: 0,
      );

      expect(find.text(cancelLabel(tester)), findsWidgets);
      expect(find.text(modifyLabel(tester)), findsWidgets);
    });

    testWidgets('are offered while the receipt covers part of the bookings',
        (tester) async {
      // 2 booked, 1 received: the received one may be the other booking.
      await pumpFriendView(
        tester,
        wish: bookedByMeAndAlice(quantity: 2),
        receivedQuantity: 1,
      );

      expect(find.text(cancelLabel(tester)), findsWidgets);
      expect(find.text(modifyLabel(tester)), findsWidgets);
    });

    testWidgets('are hidden once the receipt covers every booking',
        (tester) async {
      await pumpFriendView(
        tester,
        wish: bookedByMeAndAlice(quantity: 2),
        receivedQuantity: 2,
      );

      expect(find.text(cancelLabel(tester)), findsNothing);
      expect(find.text(modifyLabel(tester)), findsNothing);
    });

    testWidgets('are hidden once the owner confirmed receiving my gift',
        (tester) async {
      final wish = bookedByMeAndAlice(quantity: 2);
      final booking = BookedWishWithDetails(
        wish: wish,
        bookedQuantity: 1,
        wishlistName: friendWishlist.name,
        ownerPseudo: 'Alice',
        ownerId: fakeFriendUserId1,
        receiptRequest: ReceiptRequest(
          id: 'request-1',
          bookerId: fakeCurrentUserId,
          wishId: wish.id,
          ownerId: fakeFriendUserId1,
          bookerPseudo: 'Me',
          ownerPseudo: 'Alice',
          requestedAt: fakeCreatedAt,
          answer: ReceiptAnswer.received,
          answeredAt: fakeCreatedAt,
        ),
      );
      await pumpFriendView(
        tester,
        wish: wish,
        receivedQuantity: 1,
        extraOverrides: [
          bookedWishesRealtimeProvider.overrideWith(
            (ref) => Stream.value([booking].toIList()),
          ),
        ],
      );

      expect(find.text(cancelLabel(tester)), findsNothing);
      expect(find.text(modifyLabel(tester)), findsNothing);
    });
  });
}
