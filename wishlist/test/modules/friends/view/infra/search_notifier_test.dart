import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/modules/friends/view/infra/search_notifier.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/app_user.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/fake_providers.dart';
import '../../../../fixtures/mock_supabase.dart';
import '../../../../fixtures/override_utils.dart';

void main() {
  late MockUserService userService;

  setUp(() => userService = MockUserService());

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      retry: noRetry,
      overrides: lastOverrideWins([
        supabaseClientOverride(),
        userServiceProvider.overrideWithValue(userService),
      ]),
    );
    addTearDown(container.dispose);
    return container;
  }

  test('drops the current user from the results', () async {
    when(() => userService.searchUsersByEmailOrPseudo('bob')).thenAnswer(
      (_) async => [fakeCurrentAppUser, fakeFriendAppUser1].toIList(),
    );
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});

    await container.read(searchProvider.notifier).search('bob');

    expect(sub.read().value, [fakeFriendAppUser1]);
  });

  test('a response arriving after the sheet closed does not throw', () async {
    final response = Completer<IList<AppUser>>();
    when(() => userService.searchUsersByEmailOrPseudo('bob'))
        .thenAnswer((_) => response.future);
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});
    final search = container.read(searchProvider.notifier).search('bob');

    // Sheet closed: last listener gone, the autoDispose notifier goes away
    sub.close();
    await container.pump();
    expect(container.read(searchProvider.exists), isFalse);

    response.complete([fakeFriendAppUser1].toIList());
    await expectLater(search, completes);
  });

  test('an error arriving after the sheet closed does not throw', () async {
    final response = Completer<IList<AppUser>>();
    when(() => userService.searchUsersByEmailOrPseudo('bob'))
        .thenAnswer((_) => response.future);
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});
    final search = container.read(searchProvider.notifier).search('bob');

    sub.close();
    await container.pump();

    response.completeError(Exception('network'));
    await expectLater(search, completes);
  });

  test('a slow older response does not overwrite a newer one', () async {
    final slow = Completer<IList<AppUser>>();
    when(() => userService.searchUsersByEmailOrPseudo('bo'))
        .thenAnswer((_) => slow.future);
    when(() => userService.searchUsersByEmailOrPseudo('bob'))
        .thenAnswer((_) async => [fakeFriendAppUser1].toIList());
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});
    final notifier = container.read(searchProvider.notifier);

    final older = notifier.search('bo');
    await notifier.search('bob');
    slow.complete([fakeFriendAppUser2].toIList());
    await older;

    expect(sub.read().value, [fakeFriendAppUser1]);
  });

  test('keeps the current results visible while the next ones load', () async {
    final next = Completer<IList<AppUser>>();
    when(() => userService.searchUsersByEmailOrPseudo('bo'))
        .thenAnswer((_) async => [fakeFriendAppUser1].toIList());
    when(() => userService.searchUsersByEmailOrPseudo('bob'))
        .thenAnswer((_) => next.future);
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});
    final notifier = container.read(searchProvider.notifier);
    await notifier.search('bo');

    final search = notifier.search('bob');

    expect(sub.read().isRefreshing, isTrue);
    expect(sub.read().value, [fakeFriendAppUser1]);
    next.complete([fakeFriendAppUser2].toIList());
    await search;
    expect(sub.read().isLoading, isFalse);
    expect(sub.read().value, [fakeFriendAppUser2]);
  });

  test('shows a plain loading when there are no results to keep', () async {
    final next = Completer<IList<AppUser>>();
    when(() => userService.searchUsersByEmailOrPseudo('zz'))
        .thenAnswer((_) async => const IListConst([]));
    when(() => userService.searchUsersByEmailOrPseudo('bob'))
        .thenAnswer((_) => next.future);
    final container = makeContainer();
    final sub = container.listen(searchProvider, (_, __) {});
    final notifier = container.read(searchProvider.notifier);

    // First search: the initial empty list is not kept
    unawaited(notifier.search('bob'));
    expect(sub.read().hasValue, isFalse);

    // After a search without result: no stale "no user found" either
    next.complete(const IListConst([]));
    await notifier.search('zz');
    unawaited(notifier.search('bob'));
    expect(sub.read().hasValue, isFalse);
  });

  group('onQueryChanged', () {
    test('searches once the debounce delay has elapsed', () {
      fakeAsync((async) {
        when(() => userService.searchUsersByEmailOrPseudo(any()))
            .thenAnswer((_) async => const IListConst([]));
        final container = makeContainer();
        container.listen(searchProvider, (_, __) {});
        final notifier = container.read(searchProvider.notifier)
          ..onQueryChanged('b')
          ..onQueryChanged('bo');
        async.elapse(const Duration(milliseconds: 499));
        verifyNever(() => userService.searchUsersByEmailOrPseudo(any()));

        notifier.onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));
        verify(() => userService.searchUsersByEmailOrPseudo('bob')).called(1);
        verifyNoMoreInteractions(userService);
      });
    });

    test('ignores notifications that do not change the text', () {
      fakeAsync((async) {
        when(() => userService.searchUsersByEmailOrPseudo(any()))
            .thenAnswer((_) async => const IListConst([]));
        final container = makeContainer();
        container.listen(searchProvider, (_, __) {});
        final notifier = container.read(searchProvider.notifier)
          ..onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));

        // Cursor move: the controller notifies with the same text
        notifier.onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));

        verify(() => userService.searchUsersByEmailOrPseudo('bob')).called(1);
      });
    });

    test('ignores a response arriving while a newer text is debounced', () {
      fakeAsync((async) {
        final slow = Completer<IList<AppUser>>();
        when(() => userService.searchUsersByEmailOrPseudo('bob'))
            .thenAnswer((_) => slow.future);
        final container = makeContainer();
        final sub = container.listen(searchProvider, (_, __) {});
        final notifier = container.read(searchProvider.notifier)
          ..onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));

        // Typed again: the 'bob' response lands inside the new debounce
        notifier.onQueryChanged('bobx');
        slow.complete([fakeFriendAppUser1].toIList());
        async.flushMicrotasks();

        expect(sub.read().isLoading, isTrue);
      });
    });

    test('the same text retries a search that failed', () {
      fakeAsync((async) {
        var calls = 0;
        when(() => userService.searchUsersByEmailOrPseudo('bob'))
            .thenAnswer((_) async {
          if (calls++ == 0) {
            throw Exception('network');
          }
          return [fakeFriendAppUser1].toIList();
        });
        final container = makeContainer();
        final sub = container.listen(searchProvider, (_, __) {});
        final notifier = container.read(searchProvider.notifier)
          ..onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));
        expect(sub.read().hasError, isTrue);

        // A tap in the field notifies with the unchanged text
        notifier.onQueryChanged('bob');
        async.elapse(const Duration(milliseconds: 500));

        expect(sub.read().value, [fakeFriendAppUser1]);
      });
    });

    test('drops the pending search when the notifier is disposed', () {
      fakeAsync((async) {
        final container = makeContainer();
        final sub = container.listen(searchProvider, (_, __) {});
        container.read(searchProvider.notifier).onQueryChanged('bob');

        sub.close();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 1));

        expect(container.read(searchProvider.exists), isFalse);
        verifyNever(() => userService.searchUsersByEmailOrPseudo(any()));
      });
    });
  });
}
