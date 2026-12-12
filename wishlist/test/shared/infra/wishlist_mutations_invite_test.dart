import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_providers.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/wishlist_collaborator_repository.dart';
import 'package:wishlist/shared/infra/wishlist_mutations_provider.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/create_request/wishlist_create_request.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/override_utils.dart';

class _MockWishlistService extends Mock implements WishlistService {}

class _MockCollaboratorRepository extends Mock
    implements WishlistCollaboratorRepository {}

void main() {
  late _MockWishlistService service;
  late _MockCollaboratorRepository collaborators;
  late ProviderContainer container;

  const request = WishlistCreateRequest(
    name: 'Crémaillère',
    idOwner: fakeCurrentUserId,
    color: '#FFFFFF',
    order: 0,
    updatedBy: fakeCurrentUserId,
  );

  setUpAll(() => registerFallbackValue(request));

  setUp(() {
    service = _MockWishlistService();
    collaborators = _MockCollaboratorRepository();
    when(() => service.createWishlist(any()))
        .thenAnswer((_) async => fakeWishlist1);
    container = ProviderContainer(
      retry: noRetry,
      overrides: lastOverrideWins([
        wishlistServiceProvider.overrideWithValue(service),
        wishlistCollaboratorRepositoryProvider.overrideWithValue(collaborators),
      ]),
    );
    addTearDown(container.dispose);
    // Keeps the autoDispose mutation alive during the test
    container.listen(wishlistMutationsProvider, (_, __) {});
  });

  void stubInvite(Future<void> Function() answer) => when(
        () => collaborators.inviteCollaborators(
          wishlistId: any(named: 'wishlistId'),
          userIds: any(named: 'userIds'),
        ),
      ).thenAnswer((_) => answer());

  test('creates the wishlist, then invites the friend', () async {
    stubInvite(() async {});

    final created = await container
        .read(wishlistMutationsProvider.notifier)
        .create(request, inviteUserIds: ['julie']);

    expect(created, (wishlistId: fakeWishlist1.id, invited: true));
    verify(
      () => collaborators.inviteCollaborators(
        wishlistId: fakeWishlist1.id,
        userIds: ['julie'],
      ),
    ).called(1);
  });

  test(
      'a failed invitation is not an error of the creation: retrying would '
      'create a second wishlist', () async {
    stubInvite(() async => throw Exception('offline'));

    final created = await container
        .read(wishlistMutationsProvider.notifier)
        .create(request, inviteUserIds: ['julie']);

    expect(created, (wishlistId: fakeWishlist1.id, invited: false));
    verify(() => service.createWishlist(any())).called(1);
  });
}
