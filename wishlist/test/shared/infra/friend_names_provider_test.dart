import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/friendships_realtime_provider.dart';
import 'package:wishlist/shared/infra/no_retry.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/app_user.dart';

import '../../fixtures/fake_data.dart';
import '../../fixtures/fake_providers.dart';
import '../../fixtures/mock_supabase.dart';
import '../../fixtures/override_utils.dart';
import '../../pump_app.dart';

FriendsData _friendsData(
  List<AppUser> friends, {
  List<AppUser> pending = const [],
}) =>
    FriendsData(
      friends: friends.toIList(),
      pendingFriends: pending.toIList(),
      requestedFriends: const IListConst([]),
    );

void main() {
  late MockUserService userService;
  late StreamController<FriendsData> friendships;

  setUpAll(() => registerFallbackValue(const ISetConst<String>({})));

  setUp(() {
    userService = MockUserService();
    friendships = StreamController<FriendsData>();
    // Not awaited: close() never completes for a controller nobody listened to
    addTearDown(() => unawaited(friendships.close()));
  });

  ProviderContainer makeContainer({bool signedOut = false}) {
    final container = ProviderContainer(
      retry: noRetry,
      overrides: lastOverrideWins([
        supabaseClientOverride(signedOut: signedOut),
        userServiceProvider.overrideWithValue(userService),
        friendshipsRealtimeProvider.overrideWith((ref) => friendships.stream),
      ]),
    );
    addTearDown(container.dispose);
    // Keeps the autoDispose providers alive, like a listening widget.
    container.listen(visibleFriendNamesProvider, (_, __) {});
    return container;
  }

  test('asks the names of the friends and of the current user', () async {
    when(() => userService.getVisibleFriendNames(any())).thenAnswer(
      (_) async =>
          {fakeFriendUserId1: 'Alice Martin', fakeCurrentUserId: 'Moi'},
    );
    final container = makeContainer();
    friendships.add(
      _friendsData([fakeFriendAppUser1], pending: [fakePendingAppUser]),
    );

    final data = await container.read(visibleFriendNamesProvider.future);

    expect(data.names, {
      fakeFriendUserId1: 'Alice Martin',
      fakeCurrentUserId: 'Moi',
    });
    // Not the pending request: its user is not a friend
    verify(
      () => userService.getVisibleFriendNames(
        {fakeFriendUserId1, fakeCurrentUserId}.toISet(),
      ),
    ).called(1);
    expect(
      container.read(friendNameProvider(fakeFriendUserId1)),
      'Alice Martin',
    );
    expect(container.read(friendNameProvider(fakeFriendUserId2)), isNull);
  });

  test('a failed load gives no name instead of an error', () async {
    when(() => userService.getVisibleFriendNames(any()))
        .thenThrow(AppException(statusCode: 500));
    final container = makeContainer();
    friendships.add(_friendsData([fakeFriendAppUser1]));

    final data = await container.read(visibleFriendNamesProvider.future);

    expect(data.names, isEmpty);
    expect(container.read(friendNameProvider(fakeFriendUserId1)), isNull);
  });

  test('tries again some time after a failed load', () {
    fakeAsync((async) {
      var loads = 0;
      when(() => userService.getVisibleFriendNames(any()))
          .thenAnswer((_) async {
        loads++;
        if (loads == 1) {
          throw AppException(statusCode: 500);
        }
        return {fakeFriendUserId1: 'Alice Martin'};
      });
      final container = makeContainer();
      friendships.add(_friendsData([fakeFriendAppUser1]));
      async.flushMicrotasks();
      expect(loads, 1);
      expect(container.read(friendNameProvider(fakeFriendUserId1)), isNull);

      async
        ..elapse(friendNamesRetryDelay)
        ..flushMicrotasks();

      expect(loads, 2);
      expect(
        container.read(friendNameProvider(fakeFriendUserId1)),
        'Alice Martin',
      );
    });
  });

  test(
      'reloads when the app comes back to the foreground, keeping the names '
      'meanwhile', () async {
    var loads = 0;
    final second = Completer<Map<String, String>>();
    when(() => userService.getVisibleFriendNames(any())).thenAnswer((_) {
      loads++;
      return loads == 1
          ? Future.value({fakeFriendUserId1: 'Alice M.'})
          : second.future;
    });
    final container = makeContainer();
    container.listen(friendNameProvider(fakeFriendUserId1), (_, __) {});
    friendships.add(_friendsData([fakeFriendAppUser1]));
    await container.read(visibleFriendNamesProvider.future);

    WidgetsBinding.instance
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);

    expect(loads, 2);
    // Still the previous name while it reloads
    expect(container.read(friendNameProvider(fakeFriendUserId1)), 'Alice M.');

    second.complete({fakeFriendUserId1: 'Alice Martin'});
    await container.read(visibleFriendNamesProvider.future);
    expect(
      container.read(friendNameProvider(fakeFriendUserId1)),
      'Alice Martin',
    );
  });

  test('does not read anything without a session', () async {
    when(() => userService.getVisibleFriendNames(any()))
        .thenAnswer((_) async => {fakeFriendUserId1: 'Alice Martin'});
    final container = makeContainer(signedOut: true);

    final data = await container.read(visibleFriendNamesProvider.future);

    expect(data.names, isEmpty);
    verifyNever(() => userService.getVisibleFriendNames(any()));
  });

  test('reloads when the set of friends changes: a former friend has no name',
      () async {
    var loads = 0;
    when(() => userService.getVisibleFriendNames(any())).thenAnswer((_) async {
      loads++;
      return loads == 1 ? {fakeFriendUserId1: 'Alice Martin'} : const {};
    });
    final container = makeContainer();
    container.listen(friendNameProvider(fakeFriendUserId1), (_, __) {});

    friendships.add(_friendsData([fakeFriendAppUser1]));
    await container.read(visibleFriendNamesProvider.future);
    expect(
      container.read(friendNameProvider(fakeFriendUserId1)),
      'Alice Martin',
    );

    // The friendship is removed
    friendships.add(_friendsData(const []));
    await Future<void>.delayed(Duration.zero);
    await container.read(visibleFriendNamesProvider.future);
    expect(loads, 2);
    expect(container.read(friendNameProvider(fakeFriendUserId1)), isNull);

    // A pending request more, same friends: no reload
    friendships.add(_friendsData(const [], pending: [fakePendingAppUser]));
    await Future<void>.delayed(Duration.zero);
    await container.read(visibleFriendNamesProvider.future);
    expect(loads, 2);
  });

  test('without a readable session, the name is null, not an error', () {
    final container = ProviderContainer(
      retry: noRetry,
      overrides: [
        // Reading the client throws, as in widget tests without a session
        supabaseClientProvider.overrideWith((ref) => throw StateError('x')),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(friendNameProvider(fakeFriendUserId1)), isNull);
  });

  group('currentUserFriendNameProvider', () {
    test('is the name of the current user', () async {
      when(() => userService.getCurrentUserFriendName())
          .thenAnswer((_) async => 'Moi');
      final container = makeContainer();

      expect(await container.read(currentUserFriendNameProvider.future), 'Moi');
    });

    void resume() {
      WidgetsBinding.instance
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    /// Answers the loads in order; null makes that load fail.
    ProviderContainer listenTo(FakeAsync async, List<String?> answers) {
      var loads = 0;
      when(() => userService.getCurrentUserFriendName()).thenAnswer(
        (_) async => answers[loads++] ?? (throw AppException(statusCode: 500)),
      );
      final container = makeContainer();
      container.listen(currentUserFriendNameProvider, (_, __) {});
      async.flushMicrotasks();
      return container;
    }

    test('a failed first load is an error, then is tried again', () {
      fakeAsync((async) {
        final container = listenTo(async, [null, 'Moi']);
        expect(container.read(currentUserFriendNameProvider).hasError, isTrue);

        async
          ..elapse(friendNamesRetryDelay)
          ..flushMicrotasks();

        final state = container.read(currentUserFriendNameProvider);
        expect(state.hasError, isFalse);
        expect(state.value, 'Moi');
      });
    });

    test('is read again when the app comes back to the foreground', () {
      fakeAsync((async) {
        final container = listenTo(async, ['Moi', 'Autre appareil']);

        resume();
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();

        expect(
          container.read(currentUserFriendNameProvider).value,
          'Autre appareil',
        );
      });
    });

    test('keeps the last known name when a reload fails, then tries again', () {
      fakeAsync((async) {
        final container = listenTo(async, ['Moi', null, 'Nouveau']);

        container.invalidate(currentUserFriendNameProvider);
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();
        verify(() => userService.getCurrentUserFriendName()).called(2);
        final state = container.read(currentUserFriendNameProvider);
        expect(state.hasError, isFalse);
        expect(state.value, 'Moi');

        async
          ..elapse(friendNamesRetryDelay)
          ..flushMicrotasks();
        expect(container.read(currentUserFriendNameProvider).value, 'Nouveau');
      });
    });

    test('does not fall back to the last name once it was changed', () {
      fakeAsync((async) {
        final container = listenTo(async, ['Ancien', null]);

        // As the change screen does after a save
        container
          ..invalidate(lastFriendNameProvider)
          ..invalidate(currentUserFriendNameProvider);
        async
          ..elapse(Duration.zero)
          ..flushMicrotasks();

        verify(() => userService.getCurrentUserFriendName()).called(2);
        expect(container.read(currentUserFriendNameProvider).hasError, isTrue);
      });
    });

    test('a load replaced by a newer one does not become the last name', () {
      fakeAsync((async) {
        final slow = Completer<String?>();
        var loads = 0;
        when(() => userService.getCurrentUserFriendName())
            .thenAnswer((_) async {
          loads++;
          return switch (loads) {
            1 => await slow.future,
            2 => 'Nouveau',
            _ => throw AppException(statusCode: 500),
          };
        });
        final container = makeContainer();
        container.listen(currentUserFriendNameProvider, (_, __) {});
        void reload() {
          container.invalidate(currentUserFriendNameProvider);
          async
            ..elapse(Duration.zero)
            ..flushMicrotasks();
        }

        async.flushMicrotasks();
        reload();
        slow.complete('Ancien');
        async.flushMicrotasks();
        reload();

        expect(loads, 3);
        expect(container.read(currentUserFriendNameProvider).value, 'Nouveau');
      });
    });

    test('stays loading without a session', () async {
      final container = makeContainer(signedOut: true);
      container.listen(currentUserFriendNameProvider, (_, __) {});
      await pumpEventQueue();

      expect(container.read(currentUserFriendNameProvider).isLoading, isTrue);
      verifyNever(() => userService.getCurrentUserFriendName());
    });
  });

  group('watchDisplayName', () {
    Future<void> pump(WidgetTester tester, Map<String, String> names) async {
      await tester.pumpApp(
        Consumer(
          builder: (context, ref, _) => Column(
            children: [
              Text(ref.watchDisplayName(fakeFriendUserId1, 'Alice')),
              Text(ref.watchDisplayName(fakeFriendUserId2, 'Bob')),
            ],
          ),
        ),
        overrides: [
          supabaseClientOverride(),
          visibleFriendNamesOverride(names: names),
        ],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('is the name for friends when there is one, else the pseudo',
        (tester) async {
      await pump(tester, {fakeFriendUserId1: 'Alice Martin'});

      expect(find.text('Alice Martin'), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
      expect(find.text('Bob'), findsOneWidget);
    });
  });
}
