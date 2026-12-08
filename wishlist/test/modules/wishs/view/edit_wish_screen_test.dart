import 'dart:async';
import 'dart:io';

import 'package:adaptive_test/adaptive_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishs/view/screens/edit_wish_screen.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_streams_providers.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

void main() {
  testAdaptiveWidgets('$EditWishScreen golden test', (tester, variant) async {
    await tester.pumpApp(
      const EditWishScreen(wishId: 1),
      windowConfig: variant,
      overrides: wishScreenOverrides(
        wishId: 1,
        wishlistId: 1,
        wish: fakeWish1,
        wishlist: fakeWishlist1,
      ),
    );

    await tester.pumpAndSettle();

    await tester.expectGolden<EditWishScreen>(variant);
  });

  testWidgets('$EditWishScreen explains a load error and retries',
      (tester) async {
    final l10n = AppLocalizationsFr();
    var loads = 0;

    await tester.pumpPushedScreen(
      const EditWishScreen(wishId: 1),
      overrides: [
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        watchWishByIdProvider(1).overrideWith((ref) {
          loads++;
          return loads == 1
              ? Stream.error(
                  AppException(
                    statusCode: 500,
                    cause: const SocketException('Failed host lookup'),
                  ),
                )
              : Stream.value(fakeWish1);
        }),
      ],
    );

    expect(find.text(l10n.networkErrorTitle), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();

    expect(loads, 2);
    expect(find.text(l10n.networkErrorTitle), findsNothing);
    expect(find.text(fakeWish1.name), findsOneWidget);
  });

  group('when the wish fails after being loaded', () {
    late StreamController<Wish> wishes;

    setUp(() => wishes = StreamController<Wish>());
    tearDown(() => wishes.close());

    Future<void> pumpLoadedForm(WidgetTester tester) async {
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          supabaseClientOverride(),
          userServiceOverride(),
          watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
          watchWishByIdProvider(1).overrideWith((ref) => wishes.stream),
        ],
        settle: false,
      );
      wishes.add(fakeWish1);
      await tester.pumpAndSettle();
    }

    testWidgets('keeps the form, so that the edits are not lost',
        (tester) async {
      final l10n = AppLocalizationsFr();
      await pumpLoadedForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'My edit');
      wishes.addError(
        AppException(
          statusCode: 500,
          cause: const SocketException('Failed host lookup'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My edit'), findsOneWidget);
      expect(find.text(l10n.networkErrorTitle), findsNothing);
    });

    testWidgets('says that the wish is unavailable once it is gone',
        (tester) async {
      final l10n = AppLocalizationsFr();
      await pumpLoadedForm(tester);

      wishes.addError(
        AppException(
          statusCode: 500,
          cause: const PostgrestException(
            message: 'no rows',
            code: 'PGRST116',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.wishUnavailable), findsOneWidget);
    });
  });

  group('when saving', () {
    late _RecordingWishMutations mutations;

    setUp(() => mutations = _RecordingWishMutations());

    Future<void> pumpForm(WidgetTester tester) async {
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          ...wishScreenOverrides(
            wishId: 1,
            wishlistId: 1,
            wish: fakeWish1,
            wishlist: fakeWishlist1,
          ),
          wishMutationsProvider.overrideWith(() => mutations),
        ],
      );
    }

    Finder linkField() => find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == fakeWish1.linkUrl,
        );

    Future<void> tapSave(WidgetTester tester) async {
      final save = find.byType(PrimaryButton);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
    }

    testWidgets('cleans a link pasted from the keyboard', (tester) async {
      await pumpForm(tester);

      await tester.enterText(
        linkField(),
        'https://www.amazon.fr/Casque/dp/B0CHX1W1XY/ref=sr_1_1?th=1&psc=1',
      );
      await tapSave(tester);

      expect(mutations.updated?.linkUrl, 'https://www.amazon.fr/dp/B0CHX1W1XY');
    });

    testWidgets('names the link when it is too long', (tester) async {
      final l10n = AppLocalizationsFr();
      await pumpForm(tester);

      // Set as a prefilled link would be: maxLength only cuts the keyboard.
      tester.widget<TextField>(linkField()).controller!.text =
          'https://example.com/p?${'a' * 2048}';
      final save = find.byType(PrimaryButton);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(mutations.updated, isNull);
      expect(find.text(l10n.wishLinkTooLong), findsWidgets);
      expect(find.text(l10n.wishNameError), findsNothing);
      // Let the snackbar close.
      await tester.pump(const Duration(seconds: 5));
    });
  });
}

class _RecordingWishMutations extends WishMutations {
  Wish? updated;

  @override
  Future<void> update(Wish wish) async => updated = wish;
}
