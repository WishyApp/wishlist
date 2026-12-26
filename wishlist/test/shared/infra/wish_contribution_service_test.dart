import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/wish_contribution_repository_provider.dart';
import 'package:wishlist/shared/infra/wish_contribution_service.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';

class _MockWishContributionRepository extends Mock
    implements WishContributionRepository {}

void main() {
  late _MockWishContributionRepository repository;
  late WishContributionService service;

  final groupGift = fakeWish1.copyWith(
    fundingMode: WishFundingMode.groupGift,
    price: const Optional.value(100),
    currency: 'USD',
  );

  setUp(() {
    repository = _MockWishContributionRepository();
    when(
      () => repository.contribute(
        wishId: any(named: 'wishId'),
        userId: any(named: 'userId'),
        amount: any(named: 'amount'),
        currency: any(named: 'currency'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => repository.updateAmount(
        wishId: any(named: 'wishId'),
        userId: any(named: 'userId'),
        amount: any(named: 'amount'),
      ),
    ).thenAnswer((_) async {});
    final container = ProviderContainer(
      overrides: [
        userServiceOverride(),
        wishContributionRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    service = container.read(wishContributionServiceProvider);
  });

  test('a first pledge is inserted in the currency of the wish', () async {
    when(() => repository.hasPledged(wishId: groupGift.id))
        .thenAnswer((_) async => false);

    await service.contribute(groupGift, amount: 40);

    verify(
      () => repository.contribute(
        wishId: groupGift.id,
        userId: any(named: 'userId'),
        amount: 40,
        currency: 'USD',
      ),
    ).called(1);
    verifyNever(
      () => repository.updateAmount(
        wishId: any(named: 'wishId'),
        userId: any(named: 'userId'),
        amount: any(named: 'amount'),
      ),
    );
  });

  test('a pledge made elsewhere is updated, whatever the screen shows',
      () async {
    when(() => repository.hasPledged(wishId: groupGift.id))
        .thenAnswer((_) async => true);

    await service.contribute(groupGift, amount: 60);

    verify(
      () => repository.updateAmount(
        wishId: groupGift.id,
        userId: any(named: 'userId'),
        amount: 60,
      ),
    ).called(1);
  });

  test('a pledge withdrawn elsewhere is inserted again, not updated', () async {
    when(() => repository.hasPledged(wishId: groupGift.id))
        .thenAnswer((_) async => false);
    final staleWish = groupGift.copyWith(
      groupGiftProgress: const Optional.value(
        GroupGiftProgress(contributed: 30, contributors: 1, myAmount: 30),
      ),
    );

    await service.contribute(staleWish, amount: 20);

    verify(
      () => repository.contribute(
        wishId: groupGift.id,
        userId: any(named: 'userId'),
        amount: 20,
        currency: 'USD',
      ),
    ).called(1);
  });
}
