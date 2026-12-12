import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/wishs/view/copy_wish.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish/wish_repository_provider.dart';
import 'package:wishlist/shared/infra/wishlists_realtime_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

class _MockWishRepository extends Mock implements WishRepository {}

void main() {
  final l10n = AppLocalizationsFr();

  Wishlist wishlist(
    int id,
    String name, {
    String owner = fakeCurrentUserId,
    WishlistInvitationStatus? myInvitation,
    bool isClosed = false,
  }) =>
      Wishlist(
        id: id,
        // The higher the id, the more recent
        createdAt: DateTime(2024, 1, id),
        name: name,
        idOwner: owner,
        color: fakeColorBlue,
        order: 0,
        isClosed: isClosed,
        updatedBy: owner,
        updatedAt: fakeUpdatedAt,
        collaborators: [
          if (myInvitation != null)
            WishlistCollaborator(
              id: 'row-$id',
              wishlistId: id,
              userId: fakeCurrentUserId,
              status: myInvitation,
              createdAt: fakeCreatedAt,
            ),
        ],
      );

  final friendWish = Wish(
    id: 42,
    createdAt: fakeCreatedAt,
    name: 'Vélo',
    description: 'Taille M, en bleu',
    price: 349.9,
    currency: 'USD',
    linkUrl: 'https://example.com/velo',
    isFavourite: true,
    quantity: 2,
    wishlistId: 10,
    updatedBy: fakeFriendUserId1,
    updatedAt: fakeUpdatedAt,
  );

  /// The state of the creation form opened by the copy, null until then.
  GoRouterState? createFormState;

  Future<void> pumpCopy(
    WidgetTester tester, {
    required Wish wish,
    required bool isMyWish,
    required List<Wishlist> wishlists,
    List<Override> overrides = const [],
  }) async {
    createFormState = null;
    await tester.pumpRouterApp(
      '/',
      overrides: [
        supabaseClientOverride(userId: fakeCurrentUserId),
        userServiceOverride(userId: fakeCurrentUserId),
        wishlistsRealtimeProvider
            .overrideWith((ref) => Stream.value(wishlists)),
        ...overrides,
      ],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () =>
                    copyWish(context, ref, wish: wish, isMyWish: isMyWish),
                child: const Text('copy'),
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: 'wishlist/:wishlistId/create-wish',
              builder: (context, state) {
                createFormState = state;
                // Like the form: pops true once the wish is created
                return Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        onPressed: () => context.pop(true),
                        child: const Text('save'),
                      ),
                      TextButton(
                        onPressed: () => context.pop(),
                        child: const Text('leave'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
    await tester.tap(find.text('copy'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.tap(find.text(l10n.continueButton).last);
    await tester.pumpAndSettle();
  }

  bool isFormOpen() => find.text('save').evaluate().isNotEmpty;

  testWidgets(
      "adds someone else's wish to a wishlist of mine through the prefilled "
      'creation form', (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [
        wishlist(1, 'Noël'),
        wishlist(
          2,
          'Coloc',
          owner: 'julie',
          myInvitation: WishlistInvitationStatus.accepted,
        ),
      ],
    );

    expect(find.text(l10n.addToMyWishes), findsOneWidget);
    expect(find.text(l10n.copyWishDescription), findsOneWidget);
    // The most recent wishlist I can add to, a collaborative one included
    expect(find.text('Coloc'), findsOneWidget);

    await confirm(tester);

    expect(isFormOpen(), isTrue);
    final state = createFormState!;
    expect(state.pathParameters['wishlistId'], '2');
    expect(state.uri.queryParameters, {
      'name': 'Vélo',
      'link': 'https://example.com/velo',
      'description': 'Taille M, en bleu',
      'price': '349.9',
      'currency': 'USD',
      // The link of the copy is not previewed
      'is-copy': 'true',
    });
    // No image to pass on
    expect(state.extra, isNull);
  });

  testWidgets('offers only the open wishlists I am a member of',
      (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [
        wishlist(1, 'Mine'),
        wishlist(
          2,
          'Invited to',
          owner: 'julie',
          myInvitation: WishlistInvitationStatus.pending,
        ),
        wishlist(3, 'Of a friend', owner: fakeFriendUserId1),
        wishlist(4, 'Closed', isClosed: true),
      ],
    );

    // The only eligible one is preselected, the others are not offered
    expect(find.text('Mine'), findsOneWidget);
    await tester.tap(find.text('Mine'));
    await tester.pumpAndSettle();
    expect(find.text('Invited to'), findsNothing);
    expect(find.text('Of a friend'), findsNothing);
    expect(find.text('Closed'), findsNothing);
  });

  testWidgets('duplicates my own wish into its wishlist by default',
      (tester) async {
    await pumpCopy(
      tester,
      wish: fakeWish1,
      isMyWish: true,
      wishlists: [
        wishlist(1, 'Anniversaire'),
        wishlist(2, 'Plus récente'),
      ],
    );

    expect(find.text(l10n.duplicateWish), findsOneWidget);
    // Its own wishlist, although another one is more recent
    expect(find.text('Anniversaire'), findsOneWidget);

    await confirm(tester);

    expect(createFormState!.pathParameters['wishlistId'], '1');
    expect(createFormState!.uri.queryParameters['name'], fakeWish1.name);
  });

  testWidgets('opens nothing when the dialog is cancelled', (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(1, 'Noël')],
    );

    await tester.tap(find.text(l10n.cancelButton).last);
    await tester.pumpAndSettle();

    expect(isFormOpen(), isFalse);
    expect(createFormState, isNull);
  });

  testWidgets('explains when I have no wishlist to add the wish to',
      (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(3, 'Of a friend', owner: fakeFriendUserId1)],
    );

    expect(find.text(l10n.noWishlistToCopyTo), findsOneWidget);
    expect(find.text(l10n.continueButton), findsNothing);
  });

  testWidgets('says where the copy went once it is saved', (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(1, 'Noël')],
    );
    await confirm(tester);

    await tester.tap(find.text('save'));
    // Not pumpAndSettle: the snackbar animates until it closes itself
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(l10n.wishCopiedTo('Noël')), findsOneWidget);
    // Lets it close
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('says nothing when the form is left without saving',
      (tester) async {
    await pumpCopy(
      tester,
      wish: friendWish,
      isMyWish: false,
      wishlists: [wishlist(1, 'Noël')],
    );
    await confirm(tester);

    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();

    expect(find.text(l10n.wishCopiedTo('Noël')), findsNothing);
  });

  testWidgets(
      'passes no currency without a price: the form keeps the currency of '
      'the user', (tester) async {
    await pumpCopy(
      tester,
      wish: fakeWish2.copyWith(price: const Optional.value(null)),
      isMyWish: false,
      wishlists: [wishlist(1, 'Noël')],
    );
    await confirm(tester);

    final params = createFormState!.uri.queryParameters;
    expect(params.containsKey('price'), isFalse);
    expect(params.containsKey('currency'), isFalse);
  });

  group('image', () {
    /// The path the image cache answers for the image, or its error.
    late Future<String> Function() cachedImagePath;
    late _MockWishRepository repository;
    late Directory cacheDir;
    const imagePath = 'user-1/42/wish_image_1.webp';
    const imageUrl = 'https://storage.example/$imagePath';
    final wishWithImage = friendWish.copyWith(iconUrl: imagePath);

    setUp(() {
      repository = _MockWishRepository();
      when(() => repository.getWishImageUrl(imagePath)).thenReturn(imageUrl);
      cacheDir = Directory.systemTemp.createTempSync('copy_wish_test');
      addTearDown(() => cacheDir.deleteSync(recursive: true));
    });

    List<Override> imageOverrides() => [
          wishRepositoryProvider.overrideWithValue(repository),
          cachedImagePathProvider.overrideWithValue((url) {
            expect(url, imageUrl);
            return cachedImagePath();
          }),
        ];

    testWidgets('passes a copy of the cached image to the form',
        (tester) async {
      final cached = File('${cacheDir.path}/cached.webp')
        ..writeAsBytesSync([1, 2, 3]);
      cachedImagePath = () async => cached.path;

      await pumpCopy(
        tester,
        wish: wishWithImage,
        isMyWish: false,
        wishlists: [wishlist(1, 'Noël')],
        overrides: imageOverrides(),
      );
      await tester.tap(find.text(l10n.continueButton).last);
      await tester.pump();
      // The copy of the file is real I/O
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();

      final path = createFormState!.extra! as String;
      addTearDown(() {
        final copy = File(path);
        if (copy.existsSync()) {
          copy.deleteSync();
        }
      });
      // A file of its own, which the cache cannot remove under the form
      expect(path, isNot(cached.path));
      expect(path, endsWith('.webp'));
      expect(File(path).readAsBytesSync(), [1, 2, 3]);

      await tester.tap(find.text('save'));
      await tester.pump();
      // The deletion is real I/O
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );

      // Uploaded by the form, the copy is no longer needed
      expect(File(path).existsSync(), isFalse);
      // The image of the cache is left alone
      expect(cached.existsSync(), isTrue);
      // Lets the snackbar close
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('opens the form without image when it cannot be fetched',
        (tester) async {
      cachedImagePath = () async => throw const HttpException('offline');

      await pumpCopy(
        tester,
        wish: wishWithImage,
        isMyWish: false,
        wishlists: [wishlist(1, 'Noël')],
        overrides: imageOverrides(),
      );
      await confirm(tester);

      expect(isFormOpen(), isTrue);
      expect(createFormState!.extra, isNull);
    });
  });
}
