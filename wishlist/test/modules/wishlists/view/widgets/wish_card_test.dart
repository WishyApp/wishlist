import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wish_card.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_stats_card.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/providers/wishlist_theme_provider.dart';
import 'package:wishlist/shared/utils/optional.dart';
import 'package:wishlist/shared/widgets/group_gift_icon.dart';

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

  group('$WishCard group gift', () {
    final l10n = AppLocalizationsFr();
    final groupGift = fakeWish1.copyWith(
      price: const Optional.value(1250),
      isFavourite: false,
      fundingMode: WishFundingMode.groupGift,
    );
    Wish withContributed(double? contributed) => groupGift.copyWith(
          groupGiftProgress: Optional.value(
            GroupGiftProgress(
              contributed: contributed,
              contributors: contributed == null ? null : 3,
            ),
          ),
        );

    Future<void> pumpCards(WidgetTester tester, List<Wish> wishes) async {
      final session = FakeAuthSession(userId: 'user-a');
      addTearDown(session.close);
      await tester.pumpApp(
        Column(
          children: [
            for (final (index, wish) in wishes.indexed)
              WishCard(
                key: ValueKey('card-$index'),
                wish: wish,
                onTap: () {},
                isMyWishlist: false,
                cardType: WishlistStatsCardType.pending,
              ),
          ],
        ),
        overrides: [
          supabaseClientProvider.overrideWithValue(session.client),
          wishlistThemeProvider.overrideWith(
            (ref, wishlistId) => const AsyncValue.loading(),
          ),
        ],
      );
      await tester.pump();
    }

    Finder rail() => find.byKey(const ValueKey('group-gift-rail'));

    testWidgets('is as tall as a classic card with the same name', (
      tester,
    ) async {
      await pumpCards(tester, [
        groupGift.copyWith(fundingMode: WishFundingMode.booking),
        withContributed(850),
        withContributed(null),
      ]);

      final classic = tester.getSize(find.byKey(const ValueKey('card-0')));
      expect(
        tester.getSize(find.byKey(const ValueKey('card-1'))).height,
        classic.height,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('card-2'))).height,
        classic.height,
      );
    });

    testWidgets('shows the share of the target and a rail', (tester) async {
      await pumpCards(tester, [withContributed(850)]);

      expect(find.byIcon(groupGiftIcon), findsOneWidget);
      expect(
        find.text(
          l10n.groupGiftCardProgress('68\u00a0%', '1\u202f250,00\u00a0€'),
        ),
        findsOneWidget,
      );
      expect(rail(), findsOneWidget);
      final fill = tester.widget<FractionallySizedBox>(
        find.descendant(
          of: rail(),
          matching: find.byType(FractionallySizedBox),
        ),
      );
      expect(fill.widthFactor, closeTo(0.68, 1e-9));
    });

    testWidgets('hidden progress: the icon and the price only', (
      tester,
    ) async {
      await pumpCards(tester, [withContributed(null)]);

      expect(find.byIcon(groupGiftIcon), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(rail(), findsNothing);
    });

    testWidgets('complete: 100 % and a green rail', (tester) async {
      await pumpCards(tester, [withContributed(1250)]);

      expect(find.textContaining('100'), findsOneWidget);
      final fill = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.descendant(
                of: rail(),
                matching: find.byType(FractionallySizedBox),
              ),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(fill.color, AppColors.green);
    });
  });
}
