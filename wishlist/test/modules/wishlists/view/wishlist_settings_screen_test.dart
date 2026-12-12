// Fakes of freezed models: freezed 3 defines == in the mixin, which the
// lint sees on the abstract class.
// ignore_for_file: avoid_implementing_value_types

import 'dart:async';

import 'package:adaptive_test/adaptive_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_settings_app_bar.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_settings_card.dart';
import 'package:wishlist/modules/wishlists/view/wishlist_settings_screen.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/app_switch.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

class _MockWishlistService extends Mock implements WishlistService {}

class _FakeWishlist extends Fake implements Wishlist {}

class _MockWishlistCollaboratorRepository extends Mock
    implements WishlistCollaboratorRepository {}

const _homeText = 'home';
const _wishlistText = 'wishlist';

/// The settings screen pushed above stand-ins of the home and wishlist
/// screens, to see where it leads back.
List<RouteBase> _routes(int wishlistId) => [
      GoRoute(
        path: '/',
        builder: (_, __) => const Text(_homeText),
        routes: [
          GoRoute(
            path: 'wishlist/$wishlistId',
            builder: (_, __) => const Text(_wishlistText),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (_, __) =>
                    WishlistSettingsScreen(wishlistId: wishlistId),
              ),
            ],
          ),
        ],
      ),
    ];

void main() {
  final l10n = AppLocalizationsFr();
  final wishlist = fakeWishlist2;
  late _MockWishlistService service;

  setUpAll(() => registerFallbackValue(_FakeWishlist()));

  setUp(() {
    service = _MockWishlistService();
    when(() => service.updateWishlist(any()))
        .thenAnswer((invocation) async => invocation.positionalArguments.first);
    when(() => service.deleteWishlist(any())).thenAnswer((_) async {});
  });

  List<Override> overrides({Stream<Wishlist?>? wishlists}) => [
        supabaseClientOverride(userId: fakeCurrentUserId),
        // The members section: the owner's profile and the friends to invite
        watchProfileByIdProvider.overrideWith(
          (ref, userId) => Stream.value(
            Profile(id: userId, pseudo: 'Romain'),
          ),
        ),
        emptyFriendshipsRealtimeOverride(),
        watchWishlistByIdProvider(wishlist.id).overrideWith(
          (ref) => wishlists ?? Stream.value(wishlist),
        ),
        wishlistServiceProvider.overrideWithValue(service),
      ];

  Future<void> pumpScreen(
    WidgetTester tester, {
    WindowConfigData? windowConfig,
    StreamController<Wishlist?>? wishlists,
  }) async {
    await tester.pumpRouterApp(
      '/wishlist/${wishlist.id}/settings',
      windowConfig: windowConfig,
      routes: _routes(wishlist.id),
      overrides: overrides(wishlists: wishlists?.stream),
    );
    // A spinner shows until the first wishlist: pumpAndSettle would not end
    wishlists?.add(wishlist);
    await tester.pumpAndSettle();
  }

  Finder nameField() => find.byType(TextFormField);

  // The only PrimaryButton of the screen. A button text is found twice: it is
  // also laid out invisible, to keep the height of the button while loading
  Finder saveButton() => find.byType(PrimaryButton);

  // "Invite friends" is a SecondaryButton too
  // (its text is found twice, see saveButton)
  Finder deleteButton() =>
      find.widgetWithText(SecondaryButton, l10n.deleteWishlist).first;

  /// The switch of the setting titled [title]
  Finder switchOf(String title) => find.descendant(
        of: find.ancestor(
          of: find.text(title),
          matching: find.byType(WishlistSettingsCard),
        ),
        matching: find.byType(AppSwitch),
      );

  Future<void> toggle(WidgetTester tester, String title) async {
    await tester.ensureVisible(switchOf(title));
    // The members section makes the page scroll: let it settle where it
    // scrolled
    await tester.pumpAndSettle();
    await tester.tap(switchOf(title));
    await tester.pump();
  }

  bool isSaveEnabled(WidgetTester tester) =>
      tester.widget<PrimaryButton>(saveButton()).onPressed != null;

  /// Lets the success snackbar go away, so that no timer is left pending.
  Future<void> dismissSnackBar(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testAdaptiveWidgets('$WishlistSettingsScreen golden test',
      (tester, variant) async {
    await pumpScreen(tester, windowConfig: variant);

    await tester.expectGolden<WishlistSettingsScreen>(variant);
  });

  testWidgets('enables saving only once a setting changes', (tester) async {
    await pumpScreen(tester);

    expect(isSaveEnabled(tester), isFalse);

    await toggle(tester, l10n.publicWishlistLabel);
    expect(isSaveEnabled(tester), isTrue);

    await toggle(tester, l10n.publicWishlistLabel);
    expect(isSaveEnabled(tester), isFalse);
  });

  testWidgets('shows the name being typed in the app bar', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(nameField(), 'Noël 2026');
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(WishlistSettingsAppBar),
        matching: find.text('Noël 2026'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('refuses a blank name and says why', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(nameField(), '   ');
    await tester.pump();

    // Also in the field, invisible: the field only turns red
    expect(find.text(l10n.wishlistNameRequired), findsWidgets);
    expect(isSaveEnabled(tester), isFalse);
  });

  testWidgets('saves the trimmed name and the settings, then goes back',
      (tester) async {
    await pumpScreen(tester);

    await tester.enterText(nameField(), '  Noël 2026  ');
    await tester.tap(find.bySemanticsLabel(l10n.colorPurple));
    await toggle(tester, l10n.publicWishlistLabel);
    await toggle(tester, l10n.seeBookedWishesLabel);
    await tester.tap(saveButton());
    await tester.pumpAndSettle();

    final saved = verify(() => service.updateWishlist(captureAny()))
        .captured
        .single as Wishlist;
    expect(saved.id, wishlist.id);
    expect(saved.name, 'Noël 2026');
    expect(
      AppColors.getColorFromHexValue(saved.color),
      AppColors.purple,
    );
    expect(saved.visibility, WishlistVisibility.private);
    expect(saved.canOwnerSeeTakenWish, isTrue);
    expect(find.text(_wishlistText), findsOneWidget);

    await dismissSnackBar(tester);
  });

  testWidgets('goes back right away when nothing changed', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text(_wishlistText), findsOneWidget);
  });

  group('going back with unsaved changes', () {
    Future<void> changeThenGoBack(WidgetTester tester) async {
      await pumpScreen(tester);
      await tester.enterText(nameField(), 'Noël 2026');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    testWidgets('asks first, and stays to keep editing', (tester) async {
      await changeThenGoBack(tester);

      expect(find.text(l10n.unsavedChangesTitle), findsOneWidget);

      await tester.tap(find.text(l10n.unsavedChangesKeepEditing).last);
      await tester.pumpAndSettle();

      expect(find.text(l10n.unsavedChangesTitle), findsNothing);
      expect(find.text('Noël 2026'), findsWidgets);
      expect(find.text(_wishlistText), findsNothing);
    });

    testWidgets('leaves without saving once confirmed', (tester) async {
      await changeThenGoBack(tester);

      await tester.tap(find.text(l10n.unsavedChangesLeave).last);
      await tester.pumpAndSettle();

      expect(find.text(_wishlistText), findsOneWidget);
      verifyNever(() => service.updateWishlist(any()));
    });
  });

  testWidgets('warns before deleting, and deletes nothing when cancelled',
      (tester) async {
    await pumpScreen(tester);

    await tester.tap(deleteButton());
    await tester.pumpAndSettle();

    expect(find.text(l10n.deleteWishlistConfirmation), findsOneWidget);
    expect(find.text(l10n.deleteWishlistWishesWarning), findsOneWidget);
    verifyNever(() => service.deleteWishlist(any()));

    await tester.tap(find.text(l10n.cancelButton).last);
    await tester.pumpAndSettle();

    expect(find.text(l10n.deleteWishlistConfirmation), findsNothing);
    expect(find.byType(WishlistSettingsAppBar), findsOneWidget);
    verifyNever(() => service.deleteWishlist(any()));
  });

  group('dialogs take the wishlist color', () {
    Color dialogButtonColor(WidgetTester tester) {
      final button = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(PrimaryButton),
      );
      return Theme.of(tester.element(button)).primaryColor;
    }

    final wishlistColor = AppColors.getColorFromHexValue(wishlist.color);

    testWidgets('when leaving without saving', (tester) async {
      await pumpScreen(tester);
      await tester.enterText(nameField(), 'Noël 2026');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(dialogButtonColor(tester), wishlistColor);
    });

    testWidgets('when deleting', (tester) async {
      await pumpScreen(tester);
      await tester.tap(deleteButton());
      await tester.pumpAndSettle();

      expect(dialogButtonColor(tester), wishlistColor);
    });
  });

  testWidgets('deletes the wishlist once confirmed, then goes home',
      (tester) async {
    // The stream says the wishlist is gone as soon as it is deleted
    final wishlists = StreamController<Wishlist?>();
    addTearDown(wishlists.close);
    when(() => service.deleteWishlist(any())).thenAnswer((_) async {
      wishlists.add(null);
      await Future<void>.delayed(Duration.zero);
    });
    await pumpScreen(tester, wishlists: wishlists);

    await tester.tap(deleteButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.deleteButton).last);
    await tester.pumpAndSettle();

    verify(() => service.deleteWishlist(wishlist.id)).called(1);
    expect(find.text(_homeText), findsOneWidget);
    expect(find.text(l10n.wishlistDeleted), findsNothing);

    await dismissSnackBar(tester);
  });

  testWidgets('says that the wishlist is gone when deleted elsewhere',
      (tester) async {
    final wishlists = StreamController<Wishlist?>();
    addTearDown(wishlists.close);
    await pumpScreen(tester, wishlists: wishlists);

    wishlists.add(null);
    await tester.pumpAndSettle();

    expect(find.text(l10n.wishlistDeleted), findsOneWidget);
  });

  testWidgets('keeps the edits when the wishlist changes elsewhere',
      (tester) async {
    final wishlists = StreamController<Wishlist?>();
    addTearDown(wishlists.close);
    await pumpScreen(tester, wishlists: wishlists);

    await tester.enterText(nameField(), 'Noël 2026');
    wishlists.add(
      wishlist.copyWith(
        name: 'Renamed elsewhere',
        visibility: WishlistVisibility.private,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(nameField()).controller?.text,
      'Noël 2026',
    );
    expect(find.text(l10n.wishlistPrivateDescription), findsOneWidget);
  });
  testWidgets('is only open to the members of the wishlist', (tester) async {
    // A public wishlist of another user, reached by a deep link
    final othersWishlist = Wishlist(
      id: wishlist.id,
      createdAt: wishlist.createdAt,
      name: wishlist.name,
      idOwner: fakePendingUserId,
      color: wishlist.color,
      visibility: WishlistVisibility.public,
      order: 0,
      updatedBy: fakePendingUserId,
      updatedAt: wishlist.updatedAt,
    );
    await tester.pumpRouterApp(
      '/wishlist/${wishlist.id}/settings',
      routes: _routes(wishlist.id),
      overrides: overrides(wishlists: Stream.value(othersWishlist)),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.wishlistSettingsMembersOnly), findsOneWidget);
    expect(find.byType(AppSwitch), findsNothing);
  });

  group('for a collaborator', () {
    // A wishlist of another user that the current user collaborates on
    final sharedWishlist = Wishlist(
      id: wishlist.id,
      createdAt: wishlist.createdAt,
      name: wishlist.name,
      idOwner: fakePendingUserId,
      color: wishlist.color,
      order: 0,
      updatedBy: fakePendingUserId,
      updatedAt: wishlist.updatedAt,
      collaborators: [
        WishlistCollaborator(
          id: 'row-1',
          wishlistId: wishlist.id,
          userId: fakeCurrentUserId,
          status: WishlistInvitationStatus.accepted,
          createdAt: wishlist.createdAt,
        ),
      ],
    );

    Future<void> pumpShared(WidgetTester tester) async {
      await tester.pumpRouterApp(
        '/wishlist/${wishlist.id}/settings',
        routes: _routes(wishlist.id),
        overrides: overrides(wishlists: Stream.value(sharedWishlist)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
        'shows the name and the color only: visibility and bookings are the '
        "owner's", (tester) async {
      await pumpShared(tester);

      expect(nameField(), findsOneWidget);
      expect(find.byType(AppSwitch), findsNothing);
      expect(
        find.text(l10n.collaborativeWishlistOwnerSettings),
        findsOneWidget,
      );
    });

    testWidgets('offers to leave the wishlist instead of deleting it',
        (tester) async {
      await pumpShared(tester);

      expect(find.text(l10n.leaveWishlist), findsWidgets);
      expect(find.text(l10n.deleteWishlist), findsNothing);
    });

    testWidgets(
        'leaves a public wishlist and goes home, even when the wishlist '
        'comes back without them first', (tester) async {
      final publicWishlist =
          sharedWishlist.copyWith(visibility: WishlistVisibility.public);
      final wishlists = StreamController<Wishlist?>();
      addTearDown(wishlists.close);
      final collaborators = _MockWishlistCollaboratorRepository();
      // Still readable once left: the stream sends it without the member
      // before the call returns
      final left = Completer<void>();
      when(() => collaborators.leaveWishlist(any())).thenAnswer((_) {
        wishlists.add(
          Wishlist.fromJson({
            ...publicWishlist.toJson(),
            'collaborators': <Object>[],
          }),
        );
        return left.future;
      });
      await tester.pumpRouterApp(
        '/wishlist/${wishlist.id}/settings',
        routes: _routes(wishlist.id),
        overrides: [
          ...overrides(wishlists: wishlists.stream),
          wishlistCollaboratorRepositoryProvider
              .overrideWithValue(collaborators),
        ],
      );
      wishlists.add(publicWishlist);
      await tester.pumpAndSettle();

      final leaveButton =
          find.widgetWithText(SecondaryButton, l10n.leaveWishlist).first;
      await tester.ensureVisible(leaveButton);
      await tester.pumpAndSettle();
      await tester.tap(leaveButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.leaveWishlist).last);
      await tester.pump();
      await tester.pump();
      left.complete();
      await tester.pumpAndSettle();

      verify(() => collaborators.leaveWishlist(wishlist.id)).called(1);
      expect(find.text(_homeText), findsOneWidget);
      expect(find.text(l10n.wishlistSettingsMembersOnly), findsNothing);

      await dismissSnackBar(tester);
    });
  });

  testWidgets('freezes the page while saving, so that no edit is lost',
      (tester) async {
    final saving = Completer<Wishlist>();
    when(() => service.updateWishlist(any())).thenAnswer((_) => saving.future);
    await pumpScreen(tester);

    await toggle(tester, l10n.publicWishlistLabel);
    await tester.tap(saveButton());
    await tester.pump();

    // Too late for this save: ignored rather than lost when the page closes
    await tester.ensureVisible(switchOf(l10n.seeBookedWishesLabel));
    await tester.tap(
      switchOf(l10n.seeBookedWishesLabel),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(find.text(l10n.seeBookedWishesOffDescription), findsOneWidget);

    saving.complete(wishlist);
    await tester.pumpAndSettle();

    final saved = verify(() => service.updateWishlist(captureAny()))
        .captured
        .single as Wishlist;
    expect(saved.visibility, WishlistVisibility.private);
    expect(saved.canOwnerSeeTakenWish, isFalse);
    expect(find.text(_wishlistText), findsOneWidget);

    await dismissSnackBar(tester);
  });

  testWidgets('fits a narrow screen with a large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpScreen(tester);

    // An overflow would have failed the test. Next to the swatches, the
    // color title would also have broken over several lines
    final colorTitle = tester
        .renderObject<RenderParagraph>(find.text(l10n.wishlistColorLabel));
    expect(
      colorTitle.size.width,
      greaterThanOrEqualTo(colorTitle.getMaxIntrinsicWidth(double.infinity)),
    );
  });
}
