import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/widgets/dialogs/create_dialog.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

class _MockWishlistService extends Mock implements WishlistService {}

class _MockCollaboratorRepository extends Mock
    implements WishlistCollaboratorRepository {}

void main() {
  final l10n = AppLocalizationsFr();
  late _MockWishlistService service;
  late _MockCollaboratorRepository collaborators;

  setUpAll(
    () => registerFallbackValue(
      const WishlistCreateRequest(
        name: '',
        idOwner: '',
        color: '',
        order: 0,
        updatedBy: '',
      ),
    ),
  );

  setUp(() {
    service = _MockWishlistService();
    collaborators = _MockCollaboratorRepository();
    when(() => service.createWishlist(any()))
        .thenAnswer((_) async => fakeWishlist1);
    when(() => service.getNextWishlistOrderByUser(any()))
        .thenAnswer((_) async => 0);
  });

  Future<void> createWithFriend(WidgetTester tester) async {
    await tester.pumpRouterApp(
      '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showCreateDialog(
                  context,
                  ref,
                  inviteFriend: fakeFriendAppUser1,
                ),
                child: const Text('create'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: WishlistRoute(wishlistId: fakeWishlist1.id).location,
          builder: (_, __) => const Scaffold(body: Text('the new wishlist')),
        ),
        GoRoute(
          path: '/elsewhere',
          builder: (_, __) => const Scaffold(body: Text('elsewhere')),
        ),
      ],
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        wishlistServiceProvider.overrideWithValue(service),
        wishlistCollaboratorRepositoryProvider.overrideWithValue(collaborators),
      ],
    );

    await tester.tap(find.text('create'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Crémaillère');
    await tester.tap(find.text(l10n.createButton).first);
    // Not pumpAndSettle: the snackbar closes itself after a while
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('a collaborative wishlist created with a friend', () {
    testWidgets('is opened from the snackbar', (tester) async {
      when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenAnswer((_) async {});

      await createWithFriend(tester);

      expect(
        find.text(l10n.sharedWishlistCreated(fakeFriendProfile1.pseudo)),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.snackBarSeeAction));
      await tester.pumpAndSettle();

      expect(find.text('the new wishlist'), findsOneWidget);
    });

    testWidgets('is opened from the snackbar when the invitation failed',
        (tester) async {
      when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenThrow(Exception('offline'));

      await createWithFriend(tester);

      expect(find.text(l10n.sharedWishlistInviteFailed), findsOneWidget);
      await tester.tap(find.text(l10n.snackBarSeeAction));
      await tester.pumpAndSettle();

      expect(find.text('the new wishlist'), findsOneWidget);
    });

    // The snackbar is in the root overlay: it does not need the friend's page
    testWidgets('is announced after the page that created it was left',
        (tester) async {
      final creation = Completer<Wishlist>();
      when(() => service.createWishlist(any()))
          .thenAnswer((_) => creation.future);
      when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenThrow(Exception('offline'));

      await createWithFriend(tester);
      GoRouter.of(tester.element(find.text('create'))).go('/elsewhere');
      await tester.pumpAndSettle();
      expect(find.text('create'), findsNothing);

      creation.complete(fakeWishlist1);
      // The creation ends, then the snackbar slides in
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(l10n.sharedWishlistInviteFailed), findsOneWidget);
      await tester.tap(find.text(l10n.snackBarSeeAction));
      await tester.pumpAndSettle();

      expect(find.text('the new wishlist'), findsOneWidget);
    });

    // The WidgetRef of the page is dead by then: the creation must not read it
    testWidgets('is still created when the page is left during the order read',
        (tester) async {
      final order = Completer<int>();
      when(() => service.getNextWishlistOrderByUser(any()))
          .thenAnswer((_) => order.future);
      when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenAnswer((_) async {});

      await createWithFriend(tester);
      GoRouter.of(tester.element(find.text('create'))).go('/elsewhere');
      await tester.pumpAndSettle();
      expect(find.text('create'), findsNothing);

      order.complete(0);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(() => service.createWishlist(any())).called(1);
      expect(
        find.text(l10n.sharedWishlistCreated(fakeFriendProfile1.pseudo)),
        findsOneWidget,
      );
    });

    // The dialog (and its name controller) is gone while the creation runs
    testWidgets('keeps the typed name when the dialog is dismissed meanwhile',
        (tester) async {
      final order = Completer<int>();
      when(() => service.getNextWishlistOrderByUser(any()))
          .thenAnswer((_) => order.future);
      when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenAnswer((_) async {});

      await createWithFriend(tester);
      // Tap on the barrier
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      order.complete(0);
      await tester.pump();
      await tester.pump();

      final request = verify(() => service.createWishlist(captureAny()))
          .captured
          .single as WishlistCreateRequest;
      expect(request.name, 'Crémaillère');
    });
  });
}
