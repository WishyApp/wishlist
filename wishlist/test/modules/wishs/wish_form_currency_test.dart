import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/modules/wishs/view/screens/edit_wish_screen.dart';
import 'package:wishlist/modules/wishs/view/wish_form_screen.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_prefill_data/wish_prefill_data.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

class _RecordingWishMutations extends WishMutations {
  Wish? updated;
  WishCreateRequest? created;
  int createCalls = 0;

  @override
  Future<void> update(Wish wish) async => updated = wish;

  @override
  Future<void> create(WishCreateRequest request) async {
    createCalls++;
    created = request;
  }
}

/// The profile currency is loaded (the form widens the price field until).
List<Override> knownCurrency({String currency = 'EUR'}) => [
      ...currencyOverrides(currency: currency),
      currentUserCurrencyProvider.overrideWithValue(AsyncData(currency)),
    ];

void main() {
  late _RecordingWishMutations mutations;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mutations = _RecordingWishMutations();
  });

  Future<void> save(WidgetTester tester) async {
    final button = find.byType(PrimaryButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> pumpCreate(
    WidgetTester tester, {
    String userCurrency = 'USD',
    WishPrefillData? prefill,
  }) async {
    await tester.pumpPushedScreen(
      WishFormScreen(wishlistId: 1, prefill: prefill),
      overrides: [
        ...knownCurrency(currency: userCurrency),
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );
  }

  testWidgets('creates a wish in the currency of the user', (tester) async {
    await pumpCreate(tester);

    expect(find.text(r'$'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Sushi');
    await save(tester);

    expect(mutations.created?.currency, 'USD');
  });

  testWidgets('creates a wish in the prefilled currency', (tester) async {
    await pumpCreate(
      tester,
      prefill: const WishPrefillData(name: 'Sushi', currency: 'JPY'),
    );

    expect(find.text('JPY'), findsOneWidget);

    await save(tester);

    expect(mutations.created?.currency, 'JPY');
  });

  testWidgets('creates a wish in the currency picked in the sheet', (
    tester,
  ) async {
    await pumpCreate(tester, prefill: const WishPrefillData(name: 'Sushi'));

    await tester.tap(find.text(r'$'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'CHF');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('currency-CHF')));
    await tester.pumpAndSettle();

    expect(find.text('CHF'), findsOneWidget);
    await save(tester);

    expect(mutations.created?.currency, 'CHF');
  });

  testWidgets('waits for the currency of the user when saving right away', (
    tester,
  ) async {
    await tester.pumpPushedScreen(
      const WishFormScreen(wishlistId: 1),
      overrides: [
        ...knownCurrency(),
        userCurrencyProvider.overrideWith((ref, userId) async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          return 'GBP';
        }),
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );
    await tester.enterText(find.byType(TextFormField).first, 'Tea');
    final button = find.byType(PrimaryButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(mutations.created?.currency, 'GBP');
  });

  testWidgets('saves once when the button is tapped twice quickly', (
    tester,
  ) async {
    // The form listens to the user currency, which starts loading as soon as
    // it opens: the load only ends once both taps are done.
    final gate = Completer<void>();
    await tester.pumpPushedScreen(
      const WishFormScreen(wishlistId: 1),
      overrides: [
        ...knownCurrency(),
        userCurrencyProvider.overrideWith((ref, userId) async {
          await gate.future;
          return 'GBP';
        }),
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );
    await tester.enterText(find.byType(TextFormField).first, 'Tea');
    final button = find.byType(PrimaryButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(button, warnIfMissed: false);
    gate.complete();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(mutations.createCalls, 1);
  });

  testWidgets('falls back to the displayed currency when it never loads', (
    tester,
  ) async {
    await tester.pumpPushedScreen(
      const WishFormScreen(wishlistId: 1),
      overrides: [
        ...knownCurrency(currency: 'USD'),
        userCurrencyProvider.overrideWith(
          (ref, userId) => Completer<String>().future,
        ),
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );
    await tester.enterText(find.byType(TextFormField).first, 'Tea');
    final button = find.byType(PrimaryButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(mutations.created?.currency, 'USD');
  });

  group('price decimals', () {
    Finder priceField() => find.byType(TextFormField).at(1);

    String priceText(WidgetTester tester) =>
        tester.widget<TextFormField>(priceField()).controller!.text;

    Future<void> pickCurrency(
      WidgetTester tester,
      String shown,
      String code,
    ) async {
      await tester.tap(find.text(shown));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, code);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('currency-$code')));
      await tester.pumpAndSettle();
    }

    testWidgets('a JPY user cannot type a separator', (tester) async {
      await pumpCreate(tester, userCurrency: 'JPY');

      await tester.enterText(priceField(), '45');
      await tester.enterText(priceField(), '45,');

      expect(priceText(tester), '45');
    });

    testWidgets('a pasted price with too many decimals is rounded', (
      tester,
    ) async {
      await pumpCreate(tester, userCurrency: 'JPY');

      await tester.enterText(priceField(), '4500.00');

      expect(priceText(tester), '4500');
    });

    testWidgets('picking JPY rounds the price and saves it rounded', (
      tester,
    ) async {
      await pumpCreate(tester, userCurrency: 'EUR');

      await tester.enterText(find.byType(TextFormField).first, 'Sushi');
      await tester.enterText(priceField(), '29,99');
      await pickCurrency(tester, '€', 'JPY');

      expect(priceText(tester), '30');
      await save(tester);

      expect(mutations.created?.price, 30);
      expect(mutations.created?.currency, 'JPY');
    });

    testWidgets('a tap in the field does not replace the original price', (
      tester,
    ) async {
      await pumpCreate(tester, userCurrency: 'EUR');

      await tester.enterText(priceField(), '12,5');
      await pickCurrency(tester, '€', 'JPY');
      expect(priceText(tester), '13');

      await tester.tap(priceField());
      await tester.pumpAndSettle();
      await pickCurrency(tester, 'JPY', 'EUR');

      expect(priceText(tester), '12,5');
    });

    testWidgets('picking a currency with more decimals changes nothing', (
      tester,
    ) async {
      await pumpCreate(tester, userCurrency: 'JPY');

      await tester.enterText(priceField(), '45');
      await pickCurrency(tester, '¥', 'KWD');

      expect(priceText(tester), '45');
    });

    testWidgets('a KWD user can type three decimals', (tester) async {
      await pumpCreate(tester, userCurrency: 'KWD');

      await tester.enterText(priceField(), '1,234');

      expect(priceText(tester), '1,234');
    });

    testWidgets('a prefilled price is rounded to the currency', (
      tester,
    ) async {
      await pumpCreate(
        tester,
        prefill: const WishPrefillData(
          name: 'Sushi',
          price: 4500.5,
          currency: 'JPY',
        ),
      );

      expect(priceText(tester), '4501');
      await save(tester);

      expect(mutations.created?.price, 4501);
    });
  });

  group('provisional phone currency', () {
    final shown = StateProvider<String>((ref) => 'JPY');
    final loaded = StateProvider<bool>((ref) => false);

    Future<void> pumpFallback(WidgetTester tester) => tester.pumpPushedScreen(
          const WishFormScreen(
            wishlistId: 1,
            prefill: WishPrefillData(name: 'Sushi', price: 12.5),
          ),
          overrides: [
            viewerCurrencyProvider.overrideWith((ref) => ref.watch(shown)),
            currentUserCurrencyProvider.overrideWith(
              (ref) => ref.watch(loaded)
                  ? AsyncData(ref.watch(shown))
                  : const AsyncLoading<String>(),
            ),
            supabaseClientOverride(),
            userServiceOverride(),
            watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
            wishMutationsProvider.overrideWith(() => mutations),
          ],
        );

    String text(WidgetTester tester) => tester
        .widget<TextFormField>(find.byType(TextFormField).at(1))
        .controller!
        .text;

    testWidgets('does not round before the profile currency is known', (
      tester,
    ) async {
      await pumpFallback(tester);

      expect(text(tester), '12,5');
    });

    testWidgets('a JPY phone with an EUR profile keeps the decimals', (
      tester,
    ) async {
      await pumpFallback(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WishFormScreen)),
      );

      container.read(shown.notifier).state = 'EUR';
      container.read(loaded.notifier).state = true;
      await tester.pumpAndSettle();

      expect(text(tester), '12,5');
      await save(tester);
      expect(mutations.created?.price, 12.5);
      expect(mutations.created?.currency, 'EUR');
    });

    testWidgets('re-rounds from the original text at each change', (
      tester,
    ) async {
      await pumpFallback(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WishFormScreen)),
      );

      container.read(loaded.notifier).state = true;
      await tester.pumpAndSettle();
      expect(text(tester), '13');

      container.read(shown.notifier).state = 'EUR';
      await tester.pumpAndSettle();
      expect(text(tester), '12,5');
    });

    testWidgets('clearing the field while loading keeps it empty', (
      tester,
    ) async {
      await pumpFallback(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WishFormScreen)),
      );

      await tester.enterText(find.byType(TextFormField).at(1), '');
      container.read(shown.notifier).state = 'EUR';
      container.read(loaded.notifier).state = true;
      await tester.pumpAndSettle();

      expect(text(tester), '');
      await save(tester);
      expect(mutations.created?.price, isNull);
    });

    testWidgets('a paste with decimals is kept until the currency is known', (
      tester,
    ) async {
      // The guessed currency (JPY phone) has 0 decimals, but the field allows
      // 3 until the profile currency is known: '12,50' must survive.
      await pumpFallback(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WishFormScreen)),
      );

      await tester.enterText(find.byType(TextFormField).at(1), '12,50');
      expect(text(tester), '12,50');
      container.read(shown.notifier).state = 'EUR';
      container.read(loaded.notifier).state = true;
      await tester.pumpAndSettle();

      expect(text(tester), '12,50');
      await save(tester);
      expect(mutations.created?.price, 12.5);
    });

    testWidgets('saving before the profile loads rounds from the original', (
      tester,
    ) async {
      await pumpFallback(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WishFormScreen)),
      );
      container.read(shown.notifier).state = 'EUR';
      container.read(loaded.notifier).state = true;
      await tester.pump();

      await save(tester);

      expect(mutations.created?.price, 12.5);
    });
  });

  group('editing', () {
    final jpyWish = fakeWish1.copyWith(currency: 'JPY');

    Future<void> pumpEdit(WidgetTester tester) => tester.pumpPushedScreen(
          const EditWishScreen(wishId: 1),
          overrides: [
            ...knownCurrency(currency: 'USD'),
            ...wishScreenOverrides(
              wishId: 1,
              wishlistId: 1,
              wish: jpyWish,
              wishlist: fakeWishlist1,
            ),
            wishMutationsProvider.overrideWith(() => mutations),
          ],
        );

    testWidgets('keeps the currency of the wish', (tester) async {
      await pumpEdit(tester);

      expect(find.text('JPY'), findsOneWidget);

      await save(tester);

      expect(mutations.updated?.currency, 'JPY');
    });

    testWidgets('shows a legacy price rounded but saves it untouched', (
      tester,
    ) async {
      final legacy =
          jpyWish.copyWith(price: const Optional<double?>.value(4500.5));
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          ...knownCurrency(currency: 'USD'),
          ...wishScreenOverrides(
            wishId: 1,
            wishlistId: 1,
            wish: legacy,
            wishlist: fakeWishlist1,
          ),
          wishMutationsProvider.overrideWith(() => mutations),
        ],
      );

      expect(find.text('4501'), findsOneWidget);
      await save(tester);

      expect(mutations.updated?.price, 4500.5);
    });

    testWidgets('saving an untouched EUR legacy price keeps 12.345', (
      tester,
    ) async {
      final legacy = fakeWish1.copyWith(
        currency: 'EUR',
        price: const Optional<double?>.value(12.345),
      );
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          ...knownCurrency(),
          ...wishScreenOverrides(
            wishId: 1,
            wishlistId: 1,
            wish: legacy,
            wishlist: fakeWishlist1,
          ),
          wishMutationsProvider.overrideWith(() => mutations),
        ],
      );

      await save(tester);

      expect(mutations.updated?.price, 12.345);
    });

    testWidgets('editing the price saves the new value', (tester) async {
      final legacy = fakeWish1.copyWith(
        currency: 'EUR',
        price: const Optional<double?>.value(12.345),
      );
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          ...knownCurrency(),
          ...wishScreenOverrides(
            wishId: 1,
            wishlistId: 1,
            wish: legacy,
            wishlist: fakeWishlist1,
          ),
          wishMutationsProvider.overrideWith(() => mutations),
        ],
      );

      await tester.enterText(find.byType(TextFormField).at(1), '7,5');
      await save(tester);

      expect(mutations.updated?.price, 7.5);
    });

    testWidgets('saves the currency picked by the user', (tester) async {
      await pumpEdit(tester);

      await tester.tap(find.text('JPY'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'CHF');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('currency-CHF')));
      await tester.pumpAndSettle();
      await save(tester);

      expect(mutations.updated?.currency, 'CHF');
    });
  });

  test('routes carry the prefilled currency', () {
    final route = CreateWishRoute(wishlistId: 1, name: 'a', currency: 'JPY');
    expect(Uri.parse(route.location).queryParameters['currency'], 'JPY');
    expect(route.prefill?.currency, 'JPY');
    expect(
      CreateWishRoute(wishlistId: 1, name: 'a', currency: 'usd')
          .prefill
          ?.currency,
      isNull,
    );
    expect(AddWishRoute(name: 'a', currency: 'JPY').prefill?.currency, 'JPY');
    expect(AddWishRoute(name: 'a', currency: 'XYZ').prefill?.currency, isNull);
  });
}
