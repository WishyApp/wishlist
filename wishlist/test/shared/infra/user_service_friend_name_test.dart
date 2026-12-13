import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/repositories/user/user_repository.dart';
import 'package:wishlist/shared/infra/user_service.dart';

class _MockUserRepository extends Mock implements UserRepository {}

void main() {
  late _MockUserRepository repository;
  late UserService service;

  setUp(() {
    repository = _MockUserRepository();
    when(() => repository.upsertCurrentUserFriendName(any()))
        .thenAnswer((_) async {});
    when(() => repository.deleteCurrentUserFriendName())
        .thenAnswer((_) async {});
    service = UserService(repository);
  });

  test('saves the name for friends trimmed', () async {
    await service.saveCurrentUserFriendName('  Marie Dupont ');

    verify(() => repository.upsertCurrentUserFriendName('Marie Dupont'))
        .called(1);
    verifyNever(() => repository.deleteCurrentUserFriendName());
  });

  test('removes the name for friends when it is blank', () async {
    await service.saveCurrentUserFriendName('   ');

    verify(() => repository.deleteCurrentUserFriendName()).called(1);
    verifyNever(() => repository.upsertCurrentUserFriendName(any()));
  });
}
