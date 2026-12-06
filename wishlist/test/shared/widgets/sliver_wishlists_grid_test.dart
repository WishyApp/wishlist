import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/widgets/sliver_wishlists_grid.dart';
import 'package:wishlist/shared/widgets/wishlist_card.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

class _MockWishlistService extends Mock implements WishlistService {}

Wishlist _wishlist(int i) => Wishlist(
      id: 100 + i,
      createdAt: fakeCreatedAt,
      name: 'List $i',
      idOwner: fakeCurrentUserId,
      color: fakeColorBlue,
      canOwnerSeeTakenWish: true,
      order: i,
      updatedBy: fakeCurrentUserId,
      updatedAt: fakeUpdatedAt,
    );

void main() {
  setUpAll(() => registerFallbackValue(const IListConst<Wishlist>([])));

  testWidgets(
      'drops its order once a wishlist goes, even when the stream never sent '
      'the saved order (a reorder of collaborative wishlists sends no event)',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);

    final service = _MockWishlistService();
    when(() => service.updateWishlistsOrder(any())).thenAnswer((_) async {});
    var wishlists = [for (var i = 0; i < 4; i++) _wishlist(i)];
    late StateSetter setWishlists;

    await tester.pumpApp(
      StatefulBuilder(
        builder: (context, setState) {
          setWishlists = setState;
          return CustomScrollView(
            slivers: [SliverWishlistsGrid(wishlists: wishlists)],
          );
        },
      ),
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        wishlistServiceProvider.overrideWithValue(service),
      ],
    );
    await tester.pumpAndSettle();

    // Drop the first wishlist on the second one: the grid shows its own order
    final from = tester.getCenter(find.byType(WishlistCard).first);
    final to = tester.getCenter(find.byType(WishlistCard).at(1));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(seconds: 1));
    for (var i = 1; i <= 5; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 5)!);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => service.updateWishlistsOrder(any())).called(1);

    // No event for the reorder; then "List 1" is deleted, and the stream
    // reloads without it
    setWishlists(() => wishlists = [_wishlist(0), _wishlist(2), _wishlist(3)]);
    await tester.pumpAndSettle();

    expect(find.text('List 1'), findsNothing);
    expect(find.byType(WishlistCard), findsNWidgets(3));
  });
}
