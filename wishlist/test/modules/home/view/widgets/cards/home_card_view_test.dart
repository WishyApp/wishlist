import 'dart:async';

import 'package:adaptive_test/adaptive_test.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/gen/assets.gen.dart';
import 'package:wishlist/modules/home/cards/home_card_candidate.dart';
import 'package:wishlist/modules/home/view/widgets/cards/home_card_view.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/card_state/card_state_repository.dart';
import 'package:wishlist/shared/infra/repositories/card_state/card_state_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository_provider.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_streams_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/models/birthday.dart';
import 'package:wishlist/shared/models/booked_wish_removal.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wishlist_invitation/wishlist_invitation.dart';
import 'package:wishlist/shared/models/year_recap/year_recap.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/colors.dart';

import '../../../../../fixtures/fake_data.dart';
import '../../../../../fixtures/fake_providers.dart';
import '../../../../../fixtures/fake_year_recap.dart';
import '../../../../../pump_app.dart';

class MockCardStateRepository extends Mock implements CardStateRepository {}

class MockPushPermission extends Mock implements PushPermission {}

class MockReceiptRequestRepository extends Mock
    implements ReceiptRequestRepository {}

ReceiptRequest receiptRequest({
  String bookerPseudo = 'Bob',
  ReceiptAnswer? answer,
}) {
  return ReceiptRequest(
    id: 'request-1',
    bookerId: fakeFriendUserId2,
    wishId: fakeBookedWish1.wish.id,
    ownerId: fakeFriendUserId1,
    bookerPseudo: bookerPseudo,
    ownerPseudo: 'Alice',
    requestedAt: fakeNow,
    answer: answer,
    answeredAt: answer == null ? null : fakeNow,
    wishName: 'Casque',
    wishlistId: 1,
  );
}

class MockWishlistCollaboratorRepository extends Mock
    implements WishlistCollaboratorRepository {}

HomeCardCandidate card(
  HomeCardContent content, {
  HomeCardTone tone = HomeCardTone.light,
  bool dismissable = true,
}) {
  return HomeCardCandidate(
    type: 'test',
    stateKey: 'test',
    content: content,
    tone: tone,
    dismissable: dismissable,
  );
}

BookedWishRemoval removal({String pseudo = 'Alice'}) {
  return BookedWishRemoval(
    id: 7,
    ownerId: fakeFriendUserId1,
    ownerPseudo: pseudo,
    wishId: 99,
    wishName: 'Casque',
    quantity: 1,
    wishlistName: 'Anniversaire',
    removedAt: fakeNow,
  );
}

void main() {
  var hidden = 0;
  late MockCardStateRepository cardStates;
  setUp(() {
    hidden = 0;
    cardStates = MockCardStateRepository();
    when(() => cardStates.recordShown(any())).thenAnswer((_) async {});
    when(
      () => cardStates.dismiss(any(), snoozeUntil: any(named: 'snoozeUntil')),
    ).thenAnswer((_) async {});
    when(() => cardStates.getStates(any())).thenAnswer((_) async => const {});
  });

  Future<void> pumpCard(
    WidgetTester tester,
    HomeCardCandidate candidate, {
    WindowConfigData? windowConfig,
    List<Override> overrides = const [],
  }) async {
    await tester.pumpRouterApp(
      '/card',
      windowConfig: windowConfig,
      routes: [
        GoRoute(
          path: '/card',
          builder: (context, state) => Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: HomeCardView(card: candidate, onHide: () => hidden++),
              ),
            ),
          ),
        ),
        // Any other route shows where it led
        GoRoute(
          path: '/:rest(.*)',
          builder: (context, state) => Scaffold(
            body: Column(
              children: [
                Text('at ${state.uri.path}'),
                Text('query ${state.uri.query}'),
              ],
            ),
          ),
        ),
      ],
      overrides: [
        ...homeScreenOverrides(now: fakeNow),
        cardStateRepositoryProvider.overrideWithValue(cardStates),
        watchWishsFromWishlistProvider.overrideWith(
          (ref, id) => Stream.value(fakeWishes.toIList()),
        ),
        ...overrides,
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAndExpectPath(
    WidgetTester tester,
    String label,
    String path,
  ) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(find.text('at $path'), findsOneWidget);
  }

  group('contents', () {
    testWidgets('a friend birthday today opens the list of the friend',
        (tester) async {
      await pumpCard(
        tester,
        card(
          FriendBirthdayToday(fakeFriendAppUser1),
          tone: HomeCardTone.highlighted,
        ),
      );

      expect(find.text("C'est aujourd'hui !"), findsOneWidget);
      expect(find.text('Joyeux anniversaire à Alice'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir sa liste',
        '/friend/$fakeFriendUserId1',
      );
    });

    testWidgets('a friend birthday soon shows the date and the countdown',
        (tester) async {
      await pumpCard(
        tester,
        card(
          FriendBirthdaySoon(
            fakeFriendAppUser1,
            const Birthday(month: 11, day: 4),
            6,
          ),
        ),
      );

      expect(find.text('4 novembre · dans 6 jours'), findsOneWidget);
      expect(find.text('Anniversaire de Alice'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir ses wishlists',
        '/friend/$fakeFriendUserId1',
      );
    });

    testWidgets('after the birthday, opens the wishlist', (tester) async {
      await pumpCard(
        tester,
        card(
          AfterParty(
            AfterPartyOccasion.birthday,
            3,
            fakeWishlist1,
            partyDay: DateTime(2026, 3, 4),
          ),
        ),
      );

      expect(
        find.text("Ton anniversaire, c'était il y a 3 jours"),
        findsOneWidget,
      );
      expect(find.text('Tu as été gâté ?'), findsOneWidget);
      expect(
        find.text(
          'Ouvre la bonne liste ci-dessous pour cocher ce que tu as reçu.',
        ),
        findsNothing,
      );
      await tapAndExpectPath(tester, "Cocher ce que j'ai reçu", '/wishlist/1');
      expect(find.text('query received-on=2026-03-04'), findsOneWidget);
    });

    testWidgets('after Christmas yesterday, singular', (tester) async {
      await pumpCard(
        tester,
        card(
          AfterParty(
            AfterPartyOccasion.christmas,
            1,
            fakeWishlist2,
            partyDay: DateTime(2026, 12, 25),
          ),
        ),
      );

      expect(find.text("Noël, c'était hier"), findsOneWidget);
      expect(find.text('Le Père Noël est passé ?'), findsOneWidget);
      expect(
        find.text(
          'Ouvre la bonne liste ci-dessous pour cocher ce que tu as reçu.',
        ),
        findsNothing,
      );
    });

    testWidgets('after the party without a wishlist has no button',
        (tester) async {
      await pumpCard(
        tester,
        card(
          AfterParty(
            AfterPartyOccasion.birthday,
            2,
            null,
            partyDay: DateTime(2026, 3, 4),
          ),
        ),
      );

      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.text('Tu as été gâté ?'), findsOneWidget);
      expect(
        find.text(
          'Ouvre la bonne liste ci-dessous pour cocher ce que tu as reçu.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('after Christmas without a wishlist points to the grid',
        (tester) async {
      await pumpCard(
        tester,
        card(
          AfterParty(
            AfterPartyOccasion.christmas,
            2,
            null,
            partyDay: DateTime(2026, 12, 25),
          ),
        ),
      );

      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.text('Le Père Noël est passé ?'), findsOneWidget);
      expect(
        find.text(
          'Ouvre la bonne liste ci-dessous pour cocher ce que tu as reçu.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a booked reminder opens the wish', (tester) async {
      await pumpCard(
        tester,
        card(
          BookedReminder(
            fakeBookedWish1,
            ReminderOccasion.ownerBirthday,
            5,
          ),
        ),
      );

      expect(
        find.text('Rappel · Alice fête son anniversaire dans 5 jours'),
        findsOneWidget,
      );
      expect(find.text('Tu as réservé ${fakeWish1.name}'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir le wish',
        '/wishlist/${fakeWish1.wishlistId}/wish/${fakeWish1.id}',
      );
    });

    testWidgets('a booked reminder opens the wish as the Booked tab does',
        (tester) async {
      await pumpCard(
        tester,
        card(
          BookedReminder(
            fakeBookedWish1,
            ReminderOccasion.ownerBirthday,
            5,
          ),
        ),
      );

      await tester.tap(find.text('Voir le wish'));
      await tester.pumpAndSettle();

      expect(find.textContaining('quantity-display=my-booked'), findsOneWidget);
    });

    testWidgets('a booked reminder on the day does not say 0 days',
        (tester) async {
      await pumpCard(
        tester,
        card(
          BookedReminder(
            fakeBookedWish1,
            ReminderOccasion.ownerBirthday,
            0,
          ),
        ),
      );

      expect(
        find.text("Rappel · Alice fête son anniversaire aujourd'hui"),
        findsOneWidget,
      );
      expect(find.textContaining('0 jours'), findsNothing);
    });

    testWidgets('a Christmas booked reminder', (tester) async {
      await pumpCard(
        tester,
        card(BookedReminder(fakeBookedWish1, ReminderOccasion.christmas, 0)),
      );

      expect(find.text("Rappel · c'est Noël aujourd'hui"), findsOneWidget);
    });

    testWidgets('an invitation says who invites to which wishlist, and joins',
        (tester) async {
      final repository = MockWishlistCollaboratorRepository();
      when(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).thenAnswer((_) async {});
      await pumpCard(
        tester,
        card(
          WishlistInvitationReceived(
            WishlistInvitation(
              id: 'row-1',
              wishlistId: 3,
              wishlistName: 'Crémaillère',
              wishlistColor: '#FFAA00',
              ownerId: 'romain',
              ownerPseudo: 'Romain',
              createdAt: DateTime(2026, 11, 29),
            ),
          ),
          tone: HomeCardTone.highlighted,
          dismissable: false,
        ),
        overrides: [
          wishlistCollaboratorRepositoryProvider.overrideWithValue(repository),
        ],
      );

      expect(find.text('Wishlist collaborative'), findsOneWidget);
      expect(
        find.text("Romain t'invite à rejoindre la wishlist « Crémaillère »"),
        findsOneWidget,
      );
      expect(find.text('Refuser'), findsOneWidget);

      await tester.tap(find.text('Rejoindre'));
      await tester.pump();
      verify(
        () => repository.respondToInvitation(wishlistId: 3, accept: true),
      ).called(1);
      // Lets the success snackbar go away
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('the push card names the friend and asks the permission on tap',
        (tester) async {
      final service = MockPushPermission();
      var status = PushPermissionStatus.notAsked;
      when(service.request).thenAnswer((_) async {
        status = PushPermissionStatus.granted;
        return status;
      });
      await pumpCard(
        tester,
        card(const PushPermissionCard(friendPseudo: 'Léa')),
        overrides: [
          pushPermissionServiceProvider.overrideWith((ref) async => service),
        ],
      );

      expect(
        find.text("Active les notifs pour ne pas rater l'anniversaire de Léa"),
        findsOneWidget,
      );

      await tester.tap(find.text('Activer'));
      await tester.pumpAndSettle();
      verify(service.request).called(1);
      expect(status, PushPermissionStatus.granted);
    });

    testWidgets('the private name card opens its screen', (tester) async {
      await pumpCard(tester, card(const PrivateNameAnnouncement()));

      expect(find.text('Nouveau'), findsOneWidget);
      expect(find.text('Choisis ton nom privé'), findsOneWidget);
      expect(
        find.text('Seuls tes amis le verront, à la place de ton pseudo.'),
        findsOneWidget,
      );
      await tapAndExpectPath(tester, 'Choisir', '/profile/change-friend-name');
    });

    testWidgets('the push card without friend is generic', (tester) async {
      await pumpCard(tester, card(const PushPermissionCard()));

      expect(find.text('Active les notifs pour ne rien rater'), findsOneWidget);
    });

    testWidgets('an invitation ignores a second answer while the first is sent',
        (tester) async {
      final repository = MockWishlistCollaboratorRepository();
      final answer = Completer<void>();
      when(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).thenAnswer((_) => answer.future);
      await pumpCard(
        tester,
        card(
          WishlistInvitationReceived(
            WishlistInvitation(
              id: 'row-2',
              wishlistId: 4,
              wishlistName: 'Crémaillère',
              wishlistColor: '#FFAA00',
              ownerId: 'romain',
              ownerPseudo: 'Romain',
              createdAt: DateTime(2026, 11, 29),
            ),
          ),
          dismissable: false,
        ),
        overrides: [
          wishlistCollaboratorRepositoryProvider.overrideWithValue(repository),
        ],
      );

      await tester.tap(find.text('Rejoindre'));
      await tester.pump();
      await tester.tap(find.text('Refuser'));
      await tester.pump();
      answer.complete();
      await tester.pump();

      verify(
        () => repository.respondToInvitation(wishlistId: 4, accept: true),
      ).called(1);
      verifyNever(
        () => repository.respondToInvitation(wishlistId: 4, accept: false),
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    Future<MockWishlistCollaboratorRepository> pumpInvitation(
      WidgetTester tester,
      String rowId,
    ) async {
      final repository = MockWishlistCollaboratorRepository();
      await pumpCard(
        tester,
        card(
          WishlistInvitationReceived(
            WishlistInvitation(
              // The answered rows are kept app-wide: one per test
              id: rowId,
              wishlistId: 5,
              wishlistName: 'Crémaillère',
              wishlistColor: '#FFAA00',
              ownerId: 'romain',
              ownerPseudo: 'Romain',
              createdAt: DateTime(2026, 11, 29),
            ),
          ),
          dismissable: false,
        ),
        overrides: [
          wishlistCollaboratorRepositoryProvider.overrideWithValue(repository),
        ],
      );
      return repository;
    }

    testWidgets(
        'an invitation no longer valid says so, and is not answered again',
        (tester) async {
      final repository = await pumpInvitation(tester, 'row-3');
      when(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).thenThrow(
        AppException(
          statusCode: 400,
          userMessageKey: AppUserMessageKey.invitationNoLongerValid,
        ),
      );

      await tester.tap(find.text('Rejoindre'));
      await tester.pump();
      await tester.pump();

      expect(find.text("Cette invitation n'est plus valable"), findsOneWidget);
      expect(find.text('Une erreur est survenue'), findsNothing);

      await tester.tap(find.text('Refuser'));
      await tester.pump();
      verify(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).called(1);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'an answered invitation is not answered again while its card stays',
        (tester) async {
      final repository = await pumpInvitation(tester, 'row-4');
      when(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).thenAnswer((_) async {});

      await tester.tap(find.text('Rejoindre'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Rejoindre'));
      await tester.pump();

      verify(
        () => repository.respondToInvitation(wishlistId: 5, accept: true),
      ).called(1);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('an invitation whose answer failed can be answered again',
        (tester) async {
      final repository = await pumpInvitation(tester, 'row-5');
      when(
        () => repository.respondToInvitation(
          wishlistId: any(named: 'wishlistId'),
          accept: any(named: 'accept'),
        ),
      ).thenThrow(AppException(statusCode: 500));

      await tester.tap(find.text('Rejoindre'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rejoindre'));
      await tester.pump();

      verify(
        () => repository.respondToInvitation(wishlistId: 5, accept: true),
      ).called(2);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a removed wish names its owner and opens their list',
        (tester) async {
      await pumpCard(
        tester,
        card(BookedWishRemoved(removal(), canOpenList: true)),
      );

      expect(find.text('Changement chez Alice'), findsOneWidget);
      expect(
        find.text('Alice a retiré Casque que tu avais réservé'),
        findsOneWidget,
      );
      expect(find.text('!'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir sa liste',
        '/friend/$fakeFriendUserId1',
      );
    });

    testWidgets('a removed wish without an openable list only informs',
        (tester) async {
      await pumpCard(
        tester,
        card(BookedWishRemoved(removal(), canOpenList: false)),
      );

      expect(
        find.text('Alice a retiré Casque que tu avais réservé'),
        findsOneWidget,
      );
      expect(find.text('Voir sa liste'), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(
        find.text("Si tu l'as déjà acheté, tu peux toujours l'offrir."),
        findsOneWidget,
      );
    });

    testWidgets('a removed wish of an owner without pseudo is neutral',
        (tester) async {
      await pumpCard(
        tester,
        card(BookedWishRemoved(removal(pseudo: ''), canOpenList: true)),
      );

      expect(
        find.text('Un wish que tu avais réservé a été retiré'),
        findsOneWidget,
      );
      expect(find.textContaining('  '), findsNothing);
    });

    group('a receipt request', () {
      late MockReceiptRequestRepository requests;
      setUp(() {
        requests = MockReceiptRequestRepository();
        when(
          () => requests.answer(any(), received: any(named: 'received')),
        ).thenAnswer((_) async => true);
      });

      Future<void> pumpRequest(
        WidgetTester tester, {
        String bookerPseudo = 'Bob',
      }) {
        return pumpCard(
          tester,
          card(
            ReceiptRequestToAnswer(
              receiptRequest(bookerPseudo: bookerPseudo),
            ),
          ),
          overrides: [
            receiptRequestRepositoryProvider.overrideWithValue(requests),
          ],
        );
      }

      testWidgets('asks the owner if they received the wish', (tester) async {
        await pumpRequest(tester);

        expect(find.text('Demande de Bob'), findsOneWidget);
        expect(
          find.text("Bob pense t'avoir offert Casque. Tu l'as bien reçu ?"),
          findsOneWidget,
        );
        expect(find.text('?'), findsOneWidget);
      });

      testWidgets('"Oui, reçu" answers received', (tester) async {
        await pumpRequest(tester);

        await tester.tap(find.text('Oui, reçu'));
        await tester.pumpAndSettle();

        verify(() => requests.answer('request-1', received: true)).called(1);
      });

      testWidgets('a second tap while answering sends nothing more',
          (tester) async {
        final answer = Completer<bool>();
        when(
          () => requests.answer(any(), received: any(named: 'received')),
        ).thenAnswer((_) => answer.future);
        await pumpRequest(tester);

        await tester.tap(find.text('Oui, reçu'));
        await tester.pump();
        await tester.tap(find.text('Oui, reçu'));
        await tester.pump();
        answer.complete(true);
        await tester.pumpAndSettle();

        verify(() => requests.answer('request-1', received: true)).called(1);
      });

      testWidgets('"Pas encore" answers not received', (tester) async {
        await pumpRequest(tester);

        await tester.tap(find.text('Pas encore'));
        await tester.pumpAndSettle();

        verify(() => requests.answer('request-1', received: false)).called(1);
      });

      testWidgets('a booker without pseudo is neutral', (tester) async {
        await pumpRequest(tester, bookerPseudo: '');

        expect(find.text('Une question sur un cadeau'), findsOneWidget);
        expect(
          find.text(
            "Quelqu'un pense t'avoir offert Casque. Tu l'as bien reçu ?",
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('a confirmed gift tells the booker and opens the wish',
        (tester) async {
      await pumpCard(
        tester,
        card(
          ReceiptConfirmed(
            fakeBookedWish1.copyWith(
              receiptRequest: receiptRequest(answer: ReceiptAnswer.received),
            ),
          ),
        ),
      );

      expect(find.text("Aujourd'hui"), findsOneWidget);
      expect(
        find.text('Alice a bien reçu ${fakeBookedWish1.wish.name}'),
        findsOneWidget,
      );
      expect(find.text('Ton cadeau est arrivé à bon port.'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir le wish',
        '/wishlist/${fakeBookedWish1.wish.wishlistId}'
            '/wish/${fakeBookedWish1.wish.id}',
      );
    });

    testWidgets('an accepted request shows when and opens the wishlists',
        (tester) async {
      await pumpCard(
        tester,
        card(FriendAccepted(fakeFriendAppUser1, fakeNow)),
      );

      expect(find.text("Aujourd'hui"), findsOneWidget);
      expect(find.text('Alice a accepté ta demande'), findsOneWidget);
      await tapAndExpectPath(
        tester,
        'Voir ses wishlists',
        '/friend/$fakeFriendUserId1',
      );
    });

    testWidgets('Christmas with a list shows its name and wish count',
        (tester) async {
      await pumpCard(tester, card(Christmas(12, fakeWishlist2)));

      expect(find.text('Noël dans 12 jours'), findsOneWidget);
      expect(find.text('Ta liste « Noël » a 2 wishs'), findsOneWidget);
      await tapAndExpectPath(tester, 'Compléter', '/wishlist/2');
    });

    testWidgets('Christmas tomorrow is still the countdown, not the day',
        (tester) async {
      await pumpCard(tester, card(Christmas(1, fakeWishlist2)));

      expect(find.text('Ta liste « Noël » a 2 wishs'), findsOneWidget);
      expect(find.text("C'est le grand jour"), findsNothing);
      await tapAndExpectPath(tester, 'Compléter', '/wishlist/2');
    });

    testWidgets('Christmas day asks if Santa read the list', (tester) async {
      await pumpCard(tester, card(Christmas(0, fakeWishlist2)));

      expect(find.text("C'est le grand jour"), findsOneWidget);
      expect(find.textContaining('dans 0'), findsNothing);
      expect(find.text('Le Père Noël a lu ta liste ?'), findsOneWidget);
      expect(find.textContaining('Ta liste'), findsNothing);
      await tapAndExpectPath(tester, 'Voir ma liste', '/wishlist/2');
    });

    testWidgets('Christmas day without a list has no button', (tester) async {
      await pumpCard(tester, card(const Christmas(0, null)));

      expect(find.text("C'est le grand jour"), findsOneWidget);
      expect(find.text('Le Père Noël a lu ta liste ?'), findsOneWidget);
      expect(find.text('Voir ma liste'), findsNothing);
      expect(find.text('Créer ma liste de Noël'), findsNothing);
      expect(find.textContaining('Ta liste'), findsNothing);
    });

    testWidgets('Christmas without a list offers to create one',
        (tester) async {
      await pumpCard(tester, card(const Christmas(20, null)));

      expect(find.text('Noël approche'), findsOneWidget);
      await tester.tap(find.text('Créer ma liste de Noël'));
      await tester.pumpAndSettle();
      expect(find.text('Créer une wishlist'), findsOneWidget);
    });

    testWidgets('a stale wishlist asks if it is still up to date',
        (tester) async {
      await pumpCard(
        tester,
        card(StaleWishlist(fakeWishlist1, 3)),
      );

      expect(find.text('Pas touchée depuis 3 mois'), findsOneWidget);
      expect(
        find.text('« Anniversaire » est toujours à jour ?'),
        findsOneWidget,
      );
      expect(find.text("Oui, c'est bon"), findsOneWidget);
      expect(find.text('La revoir'), findsOneWidget);
    });

    testWidgets("'Oui, c'est bon' hides the card like the cross",
        (tester) async {
      await pumpCard(tester, card(StaleWishlist(fakeWishlist1, 3)));

      await tester.tap(find.text("Oui, c'est bon"));

      expect(hidden, 1);
    });

    testWidgets('"La revoir" opens the wishlist', (tester) async {
      await pumpCard(tester, card(StaleWishlist(fakeWishlist1, 3)));

      await tapAndExpectPath(
        tester,
        'La revoir',
        '/wishlist/${fakeWishlist1.id}',
      );
      expect(hidden, 0);
    });

    testWidgets('the year recap shows the numbers on a dark card',
        (tester) async {
      await pumpCard(
        tester,
        card(
          YearRecap(
            fakeYearRecap(
              stats: const YearRecapStats(received: 3, offered: 2),
            ),
          ),
          tone: HomeCardTone.dark,
        ),
      );

      expect(find.text('Ton année Wishy 2026'), findsOneWidget);
      expect(find.text('3 wishs reçus, 2 offerts'), findsOneWidget);
      expect(find.textContaining("qui t'attendait"), findsNothing);
      final decoration = tester
          .widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byType(HomeCardView),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          )
          .decoration as BoxDecoration;
      expect(decoration.color, AppColors.darkGrey);
    });

    testWidgets('the year recap card draws its own illustration in white',
        (tester) async {
      await pumpCard(
        tester,
        card(
          YearRecap(
            fakeYearRecap(
              stats: const YearRecapStats(received: 3, offered: 2),
            ),
          ),
          tone: HomeCardTone.dark,
        ),
      );

      final illustration = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(
        (illustration.bytesLoader as SvgAssetLoader).assetName,
        Assets.svg.yearRecapCard,
      );
      // The illustrations are black ink: unseen on the dark background
      expect(
        illustration.colorFilter,
        const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      );
    });

    testWidgets('a light card keeps the black ink of its illustration',
        (tester) async {
      await pumpCard(
        tester,
        card(
          const Onboarding(OnboardingStep.firstWishlist),
          dismissable: false,
        ),
      );

      expect(
        tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter,
        isNull,
      );
    });

    testWidgets('the year recap tells of a wish that waited since last year',
        (tester) async {
      await pumpCard(
        tester,
        card(
          YearRecap(
            fakeYearRecap(
              stats: YearRecapStats(
                received: 1,
                offered: 1,
                longestAwaited:
                    fakeLongestAwaited(createdOn: DateTime(2024, 6, 2)),
              ),
            ),
          ),
          tone: HomeCardTone.dark,
        ),
      );

      expect(
        find.text("Et Casque qui t'attendait depuis 2024"),
        findsOneWidget,
      );
      expect(find.text('1 wish reçu, 1 offert'), findsOneWidget);
    });

    testWidgets('the year recap says nothing of a wish created this year',
        (tester) async {
      await pumpCard(
        tester,
        card(
          YearRecap(
            fakeYearRecap(
              stats: YearRecapStats(
                received: 1,
                longestAwaited:
                    fakeLongestAwaited(createdOn: DateTime(2026, 2, 2)),
              ),
            ),
          ),
          tone: HomeCardTone.dark,
        ),
      );

      expect(find.textContaining("qui t'attendait"), findsNothing);
    });

    testWidgets('"Découvrir" opens the recap and keeps the card',
        (tester) async {
      await pumpCard(
        tester,
        card(
          YearRecap(
            fakeYearRecap(
              stats: const YearRecapStats(received: 3, offered: 2),
            ),
          ),
          tone: HomeCardTone.dark,
        ),
      );

      await tapAndExpectPath(tester, 'Découvrir', '/year-recap/2026');

      // Still in the stack until the end of its window, to see it again
      verifyNever(
        () => cardStates.dismiss(
          any(),
          snoozeUntil: any(named: 'snoozeUntil'),
        ),
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(hidden, 0);
    });

    testWidgets('onboarding step 1 opens the create dialog', (tester) async {
      await pumpCard(
        tester,
        card(
          const Onboarding(OnboardingStep.firstWishlist),
          dismissable: false,
        ),
      );

      expect(find.text('Étape 1 sur 4'), findsOneWidget);
      expect(find.text('Crée ta première wishlist'), findsOneWidget);
      await tester.tap(find.text('Créer une wishlist').first);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('onboarding step 2 opens the add friend sheet', (tester) async {
      await pumpCard(
        tester,
        card(
          const Onboarding(OnboardingStep.firstFriend),
          dismissable: false,
        ),
      );

      expect(find.text('Ajoute un ami'), findsOneWidget);
      await tester.tap(find.text('Ajouter un ami'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('onboarding step 3 opens the birthday screen', (tester) async {
      await pumpCard(tester, card(const Onboarding(OnboardingStep.birthday)));

      expect(find.text('Étape 3 sur 4'), findsOneWidget);
      await tapAndExpectPath(tester, 'Ajouter', '/profile/change-birthday');
    });

    testWidgets('onboarding step 4 opens the profile', (tester) async {
      await pumpCard(tester, card(const Onboarding(OnboardingStep.photo)));

      expect(find.text('Mets une photo'), findsOneWidget);
      await tapAndExpectPath(tester, 'Choisir une photo', '/profile');
    });
  });

  group('layout', () {
    testWidgets('a long overline uses the free width of the card',
        (tester) async {
      tester.view
        ..physicalSize = const Size(375 * 3, 800 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final booking = fakeBookedWish1.copyWith(
        ownerPseudo: 'Alexandrine-Joséphine',
      );
      await pumpCard(
        tester,
        card(BookedReminder(booking, ReminderOccasion.ownerBirthday, 5)),
      );

      final overline = find.textContaining('Rappel');
      // Half of the row would be about 150: it takes the room left by the
      // cross, up to the edge of the card
      expect(tester.getSize(overline).width, greaterThan(250));
    });

    testWidgets('the cross has a 48 px hit area', (tester) async {
      await pumpCard(tester, card(FriendBirthdayToday(fakeFriendAppUser1)));

      final size = tester.getSize(find.byType(IconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(tester.widget<IconButton>(find.byType(IconButton)).iconSize, 18);
    });
  });

  group('cross', () {
    testWidgets('calls onHide', (tester) async {
      await pumpCard(tester, card(FriendBirthdayToday(fakeFriendAppUser1)));

      await tester.tap(find.byTooltip('Masquer'));

      expect(hidden, 1);
    });

    testWidgets('is absent when the card cannot be hidden', (tester) async {
      await pumpCard(
        tester,
        card(
          const Onboarding(OnboardingStep.firstWishlist),
          dismissable: false,
        ),
      );

      expect(find.byTooltip('Masquer'), findsNothing);
    });
  });

  group('golden', () {
    for (final tone in HomeCardTone.values) {
      testAdaptiveWidgets('$HomeCardView golden test ${tone.name}',
          (tester, variant) async {
        await pumpCard(
          tester,
          card(
            tone == HomeCardTone.dark
                ? YearRecap(
                    fakeYearRecap(
                      stats: YearRecapStats(
                        received: 3,
                        offered: 2,
                        longestAwaited:
                            fakeLongestAwaited(createdOn: DateTime(2024, 6, 2)),
                      ),
                    ),
                  )
                : BookedWishRemoved(removal(), canOpenList: true),
            tone: tone,
          ),
          windowConfig: variant,
        );

        await tester.expectGolden<HomeCardView>(variant, suffix: tone.name);
      });
    }

    testAdaptiveWidgets('$HomeCardView golden test private name',
        (tester, variant) async {
      await pumpCard(
        tester,
        card(const PrivateNameAnnouncement()),
        windowConfig: variant,
      );

      await tester.expectGolden<HomeCardView>(variant, suffix: 'private_name');
    });
  });
}
