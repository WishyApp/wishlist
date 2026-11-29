import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/modules/wishs/view/screens/edit_wish_screen.dart';
import 'package:wishlist/modules/wishs/view/wish_form_screen.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_prefill_data/wish_prefill_data.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../pump_app.dart';

class _RecordingWishMutations extends WishMutations {
  Wish? updated;
  WishCreateRequest? created;

  @override
  Future<void> update(Wish wish) async => updated = wish;

  @override
  Future<void> create(WishCreateRequest request) async => created = request;
}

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
        ...currencyOverrides(currency: userCurrency),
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

  testWidgets('keeps the currency of an edited wish', (tester) async {
    final wish = fakeWish1.copyWith(currency: 'EUR');
    await tester.pumpPushedScreen(
      const EditWishScreen(wishId: 1),
      overrides: [
        ...currencyOverrides(currency: 'USD'),
        ...wishScreenOverrides(
          wishId: 1,
          wishlistId: 1,
          wish: wish,
          wishlist: fakeWishlist1,
        ),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );

    expect(find.text('EUR'), findsOneWidget);

    await save(tester);

    expect(mutations.updated?.currency, 'EUR');
  });
}
