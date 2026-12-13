import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/wish_contribution_service.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/optional.dart';
import 'package:wishlist/shared/widgets/dialogs/contribution_dialog.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

class _MockContributionService extends Mock
    implements WishContributionService {}

void main() {
  final l10n = AppLocalizationsFr();
  late _MockContributionService service;

  setUpAll(() => registerFallbackValue(fakeWish1));
  setUp(() {
    service = _MockContributionService();
    when(() => service.contribute(any(), amount: any(named: 'amount')))
        .thenAnswer((_) async {});
  });

  /// Target 1,250 €, 850 € raised: 400 € left.
  Wish groupGift({double? myAmount}) => fakeWish1.copyWith(
        price: const Optional.value(1250),
        fundingMode: WishFundingMode.groupGift,
        groupGiftProgress: Optional.value(
          GroupGiftProgress(
            contributed: 850,
            contributors: 3,
            myAmount: myAmount,
          ),
        ),
      );

  Future<void> openDialog(WidgetTester tester, Wish wish) async {
    await tester.pumpRouterApp(
      '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/wish'),
              child: const Text('the list'),
            ),
          ),
        ),
        GoRoute(
          path: '/wish',
          builder: (_, __) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () =>
                    showContributionDialog(context, ref, wish: wish),
                child: const Text('chip in'),
              ),
            ),
          ),
        ),
      ],
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        wishContributionServiceProvider.overrideWithValue(service),
      ],
    );
    await tester.tap(find.text('the list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('chip in'));
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.byKey(const ValueKey('contribution-amount'));
  String amountText(WidgetTester tester) =>
      tester.widget<TextField>(amountField()).controller!.text;
  PrimaryButton confirmButton(WidgetTester tester) => tester.widget(
        find
            .widgetWithText(
              PrimaryButton,
              l10n.confirmDialogConfirmButtonLabel,
            )
            .first,
      );

  testWidgets('offers rounded quick amounts within what is left', (
    tester,
  ) async {
    await openDialog(tester, groupGift());

    expect(find.text(l10n.groupGiftContribute), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '100,00 €'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '200,00 €'), findsOneWidget);
    // 50 % would be 500 €, more than what is left
    expect(find.widgetWithText(ActionChip, '500,00 €'), findsNothing);
    expect(
      find.text(l10n.groupGiftTheRest('400,00 €')),
      findsOneWidget,
    );
    expect(find.text(l10n.groupGiftNoMoneyReminder), findsOneWidget);
    expect(confirmButton(tester).onPressed, isNull);

    await tester.tap(find.widgetWithText(ActionChip, '200,00 €'));
    await tester.pump();
    expect(amountText(tester), '200');
    expect(confirmButton(tester).onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('contribution-remaining')));
    await tester.pump();
    expect(amountText(tester), '400');
  });

  testWidgets('refuses 0 and more than what is left', (tester) async {
    await openDialog(tester, groupGift());

    await tester.enterText(amountField(), '0');
    await tester.pump();
    expect(confirmButton(tester).onPressed, isNull);

    await tester.enterText(amountField(), '400,01');
    await tester.pump();
    expect(confirmButton(tester).onPressed, isNull);
    expect(
      find.text(l10n.groupGiftAmountOverRemaining('400,00 €')),
      findsOneWidget,
    );
  });

  testWidgets('saves the pledge and goes back to the list', (tester) async {
    await openDialog(tester, groupGift());

    await tester.enterText(amountField(), '40,5');
    await tester.pump();
    await tester.tap(find.text(l10n.confirmDialogConfirmButtonLabel).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    verify(() => service.contribute(any(), amount: 40.5)).called(1);
    expect(find.text(l10n.groupGiftContributionSaved), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.text('the list'), findsOneWidget);
  });

  testWidgets('a pledge already made can grow by what is left', (
    tester,
  ) async {
    await openDialog(tester, groupGift(myAmount: 40));

    expect(find.text(l10n.groupGiftModify), findsOneWidget);
    expect(amountText(tester), '40');
    expect(confirmButton(tester).onPressed, isNotNull);
    expect(
      find.text(l10n.groupGiftTheRest('440,00 €')),
      findsOneWidget,
    );
  });

  testWidgets('shows why the server refused the pledge', (tester) async {
    when(() => service.contribute(any(), amount: any(named: 'amount')))
        .thenThrow(
      AppException(
        statusCode: 400,
        userMessageKey: AppUserMessageKey.groupGiftOverTarget,
      ),
    );
    await openDialog(tester, groupGift());

    await tester.enterText(amountField(), '100');
    await tester.pump();
    await tester.tap(find.text(l10n.confirmDialogConfirmButtonLabel).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text(l10n.groupGiftOverTarget), findsOneWidget);
    // The dialog stays open
    expect(find.byType(ContributionDialogContent), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
