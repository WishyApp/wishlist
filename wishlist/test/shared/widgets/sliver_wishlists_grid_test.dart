import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

/// Drops the first wishlist on the second one: the grid shows its own order
Future<void> _dropFirstOnSecond(WidgetTester tester) async {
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
}

/// The names of the wishlists, in the order the grid shows them
List<String> _shownNames(WidgetTester tester) {
  final cards = find.byType(WishlistCard).evaluate().toList()
    ..sort((a, b) {
      final ra = (a.renderObject! as RenderBox).localToGlobal(Offset.zero);
      final rb = (b.renderObject! as RenderBox).localToGlobal(Offset.zero);
      return ra.dy != rb.dy ? ra.dy.compareTo(rb.dy) : ra.dx.compareTo(rb.dx);
    });
  return [
    for (final card in cards) (card.widget as WishlistCard).wishlist.name,
  ];
}

void main() {
  setUpAll(() => registerFallbackValue(const IListConst<Wishlist>([])));

  late _MockWishlistService service;
  late List<Wishlist> wishlists;
  late StateSetter setWishlists;

  Future<void> pumpGrid(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);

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
  }

  setUp(() {
    service = _MockWishlistService();
    wishlists = [for (var i = 0; i < 4; i++) _wishlist(i)];
  });

  testWidgets(
      'drops its order once a wishlist goes, even when the stream never sent '
      'the saved order (a reorder of collaborative wishlists sends no event)',
      (tester) async {
    // Nobody watches the stream: nothing reloaded
    when(() => service.updateWishlistsOrder(any()))
        .thenAnswer((_) async => null);
    await pumpGrid(tester);

    await _dropFirstOnSecond(tester);
    verify(() => service.updateWishlistsOrder(any())).called(1);

    // No event for the reorder; then "List 1" is deleted, and the stream
    // reloads without it
    setWishlists(() => wishlists = [_wishlist(0), _wishlist(2), _wishlist(3)]);
    await tester.pumpAndSettle();

    expect(find.text('List 1'), findsNothing);
    expect(find.byType(WishlistCard), findsNWidgets(3));
  });

  // Two devices of the same account: this one reorders collaborative
  // wishlists only (no event), the other reorders its own ones (an event).
  // The same wishlists come back in another order.
  testWidgets(
      'shows the wishlists reloaded after the save, then follows the stream '
      'again', (tester) async {
    final save = Completer<IList<Wishlist>?>();
    when(() => service.updateWishlistsOrder(any()))
        .thenAnswer((_) => save.future);
    await pumpGrid(tester);

    await _dropFirstOnSecond(tester);
    expect(_shownNames(tester), ['List 1', 'List 0', 'List 2', 'List 3']);

    // While saving, the stream reloads the former order (a member joined a
    // wishlist): the grid keeps its own
    setWishlists(() => wishlists = [for (var i = 0; i < 4; i++) _wishlist(i)]);
    await tester.pumpAndSettle();
    expect(_shownNames(tester), ['List 1', 'List 0', 'List 2', 'List 3']);

    // Saved, then reloaded: the other device has moved "List 3" first and
    // renamed "List 2" in the meantime
    final reloaded = [
      _wishlist(3),
      _wishlist(1),
      _wishlist(0),
      _wishlist(2).copyWith(name: 'Renamed'),
    ];
    save.complete(reloaded.lock);
    await tester.pumpAndSettle();
    expect(_shownNames(tester), ['List 3', 'List 1', 'List 0', 'Renamed']);

    // The stream brings them, then the other device reorders again: the same
    // wishlists in another order, shown as they come
    setWishlists(() => wishlists = reloaded);
    await tester.pumpAndSettle();
    setWishlists(() => wishlists = reloaded.reversed.toList());
    await tester.pumpAndSettle();
    expect(_shownNames(tester), ['Renamed', 'List 0', 'List 1', 'List 3']);
  });
}
