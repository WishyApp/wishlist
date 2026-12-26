import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishs/view/screens/edit_wish_screen.dart';
import 'package:wishlist/modules/wishs/view/wish_form_screen.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_contribution/wish_contribution.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/optional.dart';
import 'package:wishlist/shared/widgets/app_switch.dart';
import 'package:wishlist/shared/widgets/text_form_fields/app_text_field.dart';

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
  final l10n = AppLocalizationsFr();
  late _RecordingWishMutations mutations;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mutations = _RecordingWishMutations();
  });

  List<Override> knownCurrency() => [
        ...currencyOverrides(),
        currentUserCurrencyProvider.overrideWithValue(const AsyncData('EUR')),
      ];

  Finder field(String label) => find.descendant(
        of: find.widgetWithText(AppTextField, label),
        matching: find.byType(TextFormField),
      );
  Finder potField() => find.byKey(const ValueKey('pot-url-field'));
  AppSwitch groupGiftSwitch(WidgetTester tester) =>
      tester.widget<AppSwitch>(find.byType(AppSwitch));

  Future<void> tapSwitch(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(AppSwitch));
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    final button = find.byType(PrimaryButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> pumpCreate(WidgetTester tester) async {
    await tester.pumpPushedScreen(
      const WishFormScreen(wishlistId: 1),
      overrides: [
        ...knownCurrency(),
        supabaseClientOverride(),
        userServiceOverride(),
        watchWishlistByIdOverride(1, wishlist: fakeWishlist1),
        wishMutationsProvider.overrideWith(() => mutations),
      ],
    );
    await tester.enterText(field(l10n.wishNameLabel), 'Vélo');
  }

  group('creating', () {
    testWidgets('the switch is off and inactive without a price', (
      tester,
    ) async {
      await pumpCreate(tester);

      expect(groupGiftSwitch(tester).value, isFalse);
      expect(groupGiftSwitch(tester).onChanged, isNull);
      expect(find.text(l10n.groupGiftSwitchNeedsPrice), findsOneWidget);
      expect(potField(), findsNothing);

      await tester.enterText(field(l10n.wishPriceLabel), '0');
      await tester.pump();
      expect(groupGiftSwitch(tester).onChanged, isNull);
    });

    testWidgets('the first price typed makes the switch active', (
      tester,
    ) async {
      await pumpCreate(tester);

      await tester.enterText(field(l10n.wishPriceLabel), '25');
      await tester.pump();

      expect(groupGiftSwitch(tester).onChanged, isNotNull);
      expect(find.text(l10n.groupGiftSwitchNeedsPrice), findsNothing);
    });

    testWidgets('on: one item, and the pot link shows', (tester) async {
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishQuantityLabel), '3');
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();

      await tapSwitch(tester);

      expect(groupGiftSwitch(tester).value, isTrue);
      expect(find.text(l10n.groupGiftSwitchDescription), findsOneWidget);
      expect(potField(), findsOneWidget);
      final quantity = tester.widget<TextFormField>(
        field(l10n.wishQuantityLabel),
      );
      expect(quantity.controller!.text, '1');
      expect(quantity.enabled, isFalse);

      // Off again: the quantity typed comes back
      await tapSwitch(tester);
      expect(
        tester
            .widget<TextFormField>(field(l10n.wishQuantityLabel))
            .controller!
            .text,
        '3',
      );
    });

    testWidgets('saves a group gift with its pot link', (tester) async {
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tapSwitch(tester);
      await tester.enterText(
        field(l10n.groupGiftPotUrlLabel),
        ' https://pot.example/velo ',
      );

      await save(tester);

      final created = mutations.created!;
      expect(created.fundingMode, WishFundingMode.groupGift);
      expect(created.potUrl, 'https://pot.example/velo');
      expect(created.quantity, 1);
      expect(created.price, 1250);
    });

    testWidgets(
        'the pot link can be pasted and opened once filled, like the wish link',
        (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.getData'
            ? {'text': ' https://pot.example/velo '}
            : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tapSwitch(tester);

      // Nothing to open yet: only the paste button
      expect(
        find.descendant(
          of: potField(),
          matching: find.byTooltip(l10n.openLink),
        ),
        findsNothing,
      );
      final paste = find.descendant(
        of: potField(),
        matching: find.byTooltip(l10n.paste),
      );
      await tester.ensureVisible(paste);
      await tester.tap(paste);
      await tester.pump();

      expect(
        tester
            .widget<TextFormField>(field(l10n.groupGiftPotUrlLabel))
            .controller!
            .text,
        'https://pot.example/velo',
      );
      // The wish link is left alone
      expect(
        tester
            .widget<TextFormField>(field(l10n.wishLinkLabel))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        find.descendant(
          of: potField(),
          matching: find.byTooltip(l10n.openLink),
        ),
        findsOneWidget,
      );
    });

    testWidgets('hiding the link keeps it, but it is not saved while off', (
      tester,
    ) async {
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tapSwitch(tester);
      await tester.enterText(
        field(l10n.groupGiftPotUrlLabel),
        'https://pot.example/velo',
      );

      await tapSwitch(tester);
      expect(potField(), findsNothing);
      await tapSwitch(tester);
      expect(
        tester
            .widget<TextFormField>(field(l10n.groupGiftPotUrlLabel))
            .controller!
            .text,
        'https://pot.example/velo',
      );

      await tapSwitch(tester);
      await save(tester);

      expect(mutations.created!.fundingMode, WishFundingMode.booking);
      expect(mutations.created!.potUrl, isNull);
    });

    testWidgets('refuses a group gift whose price was cleared', (
      tester,
    ) async {
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tapSwitch(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '');

      final button = find.byType(PrimaryButton);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(mutations.created, isNull);
      expect(find.text(l10n.groupGiftNeedsPrice), findsOneWidget);
      // Let the snackbar close.
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('reduced animations: the link shows at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tester.ensureVisible(find.byType(AppSwitch));

      expect(find.byType(AnimatedSize), findsNothing);
      await tester.tap(find.byType(AppSwitch));
      await tester.pump();

      expect(potField(), findsOneWidget);
      expect(find.byType(AnimatedSize), findsNothing);
    });

    testWidgets('the link is revealed by an animation', (tester) async {
      await pumpCreate(tester);
      await tester.enterText(field(l10n.wishPriceLabel), '1250');
      await tester.pump();
      await tester.ensureVisible(find.byType(AppSwitch));

      final animatedSize = tester.widget<AnimatedSize>(
        find.byType(AnimatedSize),
      );
      expect(animatedSize.duration, const Duration(milliseconds: 250));
    });
  });

  group('editing', () {
    Future<void> pumpEdit(WidgetTester tester, Wish wish) async {
      await tester.pumpPushedScreen(
        const EditWishScreen(wishId: 1),
        overrides: [
          ...knownCurrency(),
          ...wishScreenOverrides(
            wishId: 1,
            wishlistId: 1,
            wish: wish,
            wishlist: fakeWishlist1,
          ),
          wishMutationsProvider.overrideWith(() => mutations),
        ],
      );
    }

    final groupGift = fakeWish1.copyWith(
      fundingMode: WishFundingMode.groupGift,
      potUrl: const Optional.value('https://pot.example/iphone'),
    );

    testWidgets('a booked wish cannot become a group gift', (tester) async {
      await pumpEdit(
        tester,
        fakeWish1.copyWith(takenByUser: [fakeWishTakenByUser].lock),
      );

      expect(groupGiftSwitch(tester).onChanged, isNull);
      expect(find.text(l10n.wishHasBookings), findsOneWidget);
    });

    testWidgets('pledges lock the switch and the currency', (tester) async {
      await pumpEdit(
        tester,
        groupGift.copyWith(
          contributions: [
            WishContribution(
              id: 'pledge-1',
              userId: fakeFriendUserId1,
              createdAt: fakeCreatedAt,
            ),
          ].lock,
          groupGiftProgress: const Optional.value(
            GroupGiftProgress(contributed: 100, contributors: 1),
          ),
        ),
      );

      expect(groupGiftSwitch(tester).value, isTrue);
      expect(groupGiftSwitch(tester).onChanged, isNull);
      expect(find.text(l10n.groupGiftLockedByContributions), findsOneWidget);
      final currencyButton = tester.widget<TextButton>(
        find.ancestor(of: find.text('€'), matching: find.byType(TextButton)),
      );
      expect(currencyButton.onPressed, isNull);
    });

    testWidgets('turning a group gift off clears its pot link', (
      tester,
    ) async {
      await pumpEdit(tester, groupGift);

      expect(
        tester
            .widget<TextFormField>(field(l10n.groupGiftPotUrlLabel))
            .controller!
            .text,
        'https://pot.example/iphone',
      );
      await tapSwitch(tester);
      await save(tester);

      expect(mutations.updated!.fundingMode, WishFundingMode.booking);
      expect(mutations.updated!.potUrl, isNull);
    });

    testWidgets('keeps a group gift and its pot link', (tester) async {
      await pumpEdit(tester, groupGift);

      await save(tester);

      expect(mutations.updated!.fundingMode, WishFundingMode.groupGift);
      expect(mutations.updated!.potUrl, 'https://pot.example/iphone');
      expect(mutations.updated!.quantity, 1);
    });
  });
}
