import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/modules/wishs/view/widgets/group_gift_progress_section.dart';
import 'package:wishlist/shared/infra/wish_contribution_service.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_contribution/wish_contribution.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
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
    when(() => service.withdraw(any())).thenAnswer((_) async {});
  });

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

  WishContribution pledge(String userId, String pseudo) => WishContribution(
        id: 'pledge-$userId',
        userId: userId,
        createdAt: fakeCreatedAt,
        userPseudo: pseudo,
      );

  Wish groupGift({
    double? contributed = 850,
    double? myAmount,
    List<WishContribution>? contributions,
    String? potUrl,
  }) =>
      fakeWish1.copyWith(
        price: const Optional.value(1250),
        fundingMode: WishFundingMode.groupGift,
        potUrl: Optional.value(potUrl),
        contributions: (contributions ??
                [
                  pledge(fakeFriendUserId2, 'Bob'),
                  if (myAmount != null) pledge(fakeCurrentUserId, 'Moi'),
                ])
            .lock,
        groupGiftProgress: Optional.value(
          GroupGiftProgress(
            contributed: contributed,
            contributors: contributed == null ? null : 2,
            myAmount: myAmount,
          ),
        ),
      );

  Future<void> pumpView(
    WidgetTester tester, {
    required Wish wish,
    Wishlist? wishlist,
    int receivedQuantity = 0,
    List<Override> extraOverrides = const [],
  }) async {
    final list = wishlist ?? friendWishlist;
    await tester.pumpApp(
      const ConsultWishScreen(wishIds: [1], initialIndex: 0),
      overrides: wishScreenOverrides(
        wishId: wish.id,
        wishlistId: wish.wishlistId,
        wish: wish,
        wishlist: list,
        receipts: () => Stream.value(
          (receivedQuantity > 0
                  ? [
                      CompletedWishWithDetails(
                        wish: wish,
                        fromWishlistId: wish.wishlistId,
                        fromWishlistName: list.name,
                        ownerPseudo: 'Alice',
                        ownerId: list.idOwner,
                        completedAt: fakeCreatedAt,
                        quantity: receivedQuantity,
                      ),
                    ]
                  : <CompletedWishWithDetails>[])
              .toIList(),
        ),
      )..addAll([
          wishContributionServiceProvider.overrideWithValue(service),
          ...extraOverrides,
        ]),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a friend sees the progress and can chip in', (tester) async {
    await pumpView(tester, wish: groupGift());

    expect(find.byType(GroupGiftProgressSection), findsWidgets);
    expect(
      find.text(
        l10n.groupGiftRaised('850,00 €', '1 250,00 €'),
      ),
      findsWidgets,
    );
    expect(find.text('68 %'), findsWidgets);
    expect(find.text(l10n.groupGiftRemaining('400,00 €')), findsWidgets);
    expect(
      find.byKey(const ValueKey('group-gift-contributors')),
      findsWidgets,
    );
    expect(find.text(l10n.groupGiftContribute), findsWidgets);
    expect(find.text(l10n.iWantToGiveIt), findsNothing);
    expect(find.text(l10n.groupGiftWithdraw), findsNothing);
  });

  testWidgets('the progress shows whole above the description, pot included',
      (tester) async {
    // A common phone (390 × 844); a smaller screen scrolls the progress
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpView(
      tester,
      wish: groupGift(myAmount: 50, potUrl: 'https://pot.example/velo'),
    );

    // A pot button once took the row and wrapped the label letter by letter
    final label = tester.getRect(find.text(l10n.groupGiftLabel).first);
    expect(label.height, lessThan(30));
    // Not cut by the room it shares with the description
    final mine = tester.getRect(
      find.text(l10n.groupGiftMyContribution('50,00\u00a0€')).first,
    );
    final description =
        tester.getRect(find.text(l10n.wishDescriptionLabel).first);
    expect(mine.bottom, lessThanOrEqualTo(description.top));
  });

  testWidgets('"Participer" opens the pledge dialog', (tester) async {
    await pumpView(tester, wish: groupGift());

    await tester.tap(find.text(l10n.groupGiftContribute).first);
    await tester.pumpAndSettle();

    expect(find.byType(ContributionDialogContent), findsWidgets);
  });

  testWidgets('a friend who pledged can change or withdraw it', (
    tester,
  ) async {
    await pumpView(tester, wish: groupGift(myAmount: 40));

    expect(find.text(l10n.groupGiftModify), findsWidgets);
    expect(find.text(l10n.groupGiftWithdraw), findsWidgets);
    expect(
      find.text(l10n.groupGiftMyContribution('40,00 €')),
      findsWidgets,
    );
    expect(
      find.byKey(const ValueKey('group-gift-contributors')),
      findsWidgets,
    );

    await tester.tap(find.text(l10n.groupGiftWithdraw).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.confirmDialogConfirmButtonLabel).last);
    await tester.pumpAndSettle();

    verify(() => service.withdraw(any())).called(1);
  });

  testWidgets('complete: no new pledge, but a pledger can still change it', (
    tester,
  ) async {
    await pumpView(tester, wish: groupGift(contributed: 1250));

    expect(find.text(l10n.groupGiftComplete), findsWidgets);
    expect(find.text(l10n.groupGiftContribute), findsNothing);
  });

  testWidgets('nothing to do once the owner received it', (tester) async {
    await pumpView(tester, wish: groupGift(myAmount: 40), receivedQuantity: 1);

    expect(find.text(l10n.groupGiftContribute), findsNothing);
    expect(find.text(l10n.groupGiftModify), findsNothing);
    expect(find.text(l10n.groupGiftWithdraw), findsNothing);
  });

  testWidgets('the owner who hides the bookings sees no progress nor names', (
    tester,
  ) async {
    await pumpView(
      tester,
      wish: groupGift(contributed: null, contributions: []),
      wishlist: fakeWishlist1.copyWith(canOwnerSeeTakenWish: false),
    );

    expect(find.text(l10n.groupGiftProgressHidden), findsWidgets);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text(l10n.groupGiftContribute), findsNothing);
    expect(find.text(l10n.editButton), findsWidgets);
  });

  testWidgets('a friend whose pledge stays on a list made private sees only it',
      (
    tester,
  ) async {
    await pumpView(
      tester,
      wish: groupGift(
        contributed: null,
        myAmount: 40,
        contributions: [pledge(fakeCurrentUserId, 'Moi')],
      ),
    );

    // The text for the owner does not show under the pledge
    expect(find.text(l10n.groupGiftProgressHidden), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('Ta participation'), findsWidgets);
  });

  testWidgets('the owner who shows the bookings sees the progress', (
    tester,
  ) async {
    await pumpView(tester, wish: groupGift(), wishlist: fakeWishlist1);

    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(find.text(l10n.groupGiftContribute), findsNothing);
  });

  testWidgets('the pledgers are avatars, their names in the tooltip', (
    tester,
  ) async {
    await pumpView(
      tester,
      wish: groupGift(
        contributions: [
          for (final (i, name) in ['A', 'B', 'C', 'D', 'E'].indexed)
            pledge('user-$i', name),
        ],
      ),
    );

    expect(find.text('A'), findsNothing);
    final tooltip = tester.widget<Tooltip>(
      find
          .descendant(
            of: find.byKey(const ValueKey('group-gift-contributors')).first,
            matching: find.byType(Tooltip),
          )
          .first,
    );
    expect(tooltip.message, '• A\n• B\n• C\n• D\n• E');
  });

  testWidgets('shows the pot link when there is one', (tester) async {
    await pumpView(
      tester,
      wish: groupGift(potUrl: 'https://pot.example/velo'),
    );

    final pot = find.byKey(const ValueKey('group-gift-open-pot'));
    expect(pot, findsWidgets);
    expect(tester.widget<IconButton>(pot.first).tooltip, l10n.groupGiftOpenPot);
  });

  testWidgets('no pot button without a pot link', (tester) async {
    await pumpView(tester, wish: groupGift());

    expect(find.byKey(const ValueKey('group-gift-open-pot')), findsNothing);
  });
}
