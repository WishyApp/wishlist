import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wish_card.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_card.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/theme/providers/wishlist_theme_provider.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/mock_supabase.dart';
import '../../../../pump_app.dart';

void main() {
  group('$WishCard favourite heart', () {
    final calls = <bool>[];

    setUp(calls.clear);

    Future<void> pumpCard(
      WidgetTester tester, {
      required bool isFavourite,
      bool isMyWishlist = true,
      Future<bool> Function()? onSave,
    }) async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      await tester.pumpApp(
        WishCard(
          wish: fakeWish1.copyWith(isFavourite: isFavourite),
          onTap: () {},
          isMyWishlist: isMyWishlist,
          cardType: WishlistStatsCardType.pending,
          onFavouriteChanged: ({required isFavourite}) {
            calls.add(isFavourite);
            return onSave?.call() ?? Future.value(true);
          },
        ),
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          // The real one loads the wishlist from Supabase
          wishlistThemeProvider.overrideWith(
            (ref, wishlistId) => const AsyncValue.loading(),
          ),
        ],
      );
      await tester.pump();
    }

    testWidgets('flips on tap before the save completes', (tester) async {
      final pending = Completer<bool>();
      await pumpCard(tester, isFavourite: false, onSave: () => pending.future);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(calls, [true]);

      pending.complete(true);
      await tester.pump();
    });

    testWidgets('a second tap while saving is ignored', (tester) async {
      final pending = Completer<bool>();
      await pumpCard(tester, isFavourite: false, onSave: () => pending.future);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();

      expect(calls, [true]);
      expect(find.byIcon(Icons.favorite), findsOneWidget);

      pending.complete(true);
      await tester.pump();
    });

    testWidgets(
        'a tap after the save, before the stream confirms, '
        'reverses the shown value', (tester) async {
      await pumpCard(tester, isFavourite: false);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();

      // The wish still says "not favourite": the second tap must not send
      // the same value again.
      expect(calls, [true, false]);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    });

    testWidgets('a change from another device wins over the shown value',
        (tester) async {
      await pumpCard(tester, isFavourite: false);

      // Favourite then back: the shown value matches the saved one again,
      // and the stream has nothing new to report.
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();
      expect(calls, [true, false]);

      // Another device marks it favourite.
      await pumpCard(tester, isFavourite: true);

      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('a failed save rolls the heart back', (tester) async {
      await pumpCard(
        tester,
        isFavourite: false,
        onSave: () => Future.value(false),
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.pump();

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsNothing);
    });

    testWidgets('a throwing save rolls back and reports the error',
        (tester) async {
      await pumpCard(
        tester,
        isFavourite: false,
        onSave: () => Future.error(StateError('boom')),
      );

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isA<StateError>());
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);

      // Not locked: the next tap saves again.
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      await tester.pump();
      expect(calls, [true, true]);
      expect(tester.takeException(), isA<StateError>());
    });

    testWidgets("the owner's heart is labelled for screen readers",
        (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCard(tester, isFavourite: false);

      expect(find.bySemanticsLabel('Ajouter aux favoris'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();

      expect(find.bySemanticsLabel('Retirer des favoris'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("a friend's favourite heart cannot be tapped", (tester) async {
      await pumpCard(tester, isFavourite: true, isMyWishlist: false);

      await tester.tap(find.byIcon(Icons.favorite), warnIfMissed: false);
      await tester.pump();

      expect(calls, isEmpty);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });
  });
}
