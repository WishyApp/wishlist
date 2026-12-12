import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/utils/first_event_timeout.dart';

void main() {
  // Real timers: short enough to keep the suite fast, with margins wide
  // enough not to be flaky
  const timeLimit = Duration(milliseconds: 300);
  const beforeTimeLimit = Duration(milliseconds: 50);
  const afterTimeLimit = Duration(milliseconds: 600);

  group('timeoutFirstEvent', () {
    late StreamController<int> source;
    late List<int> events;
    late List<Object> errors;
    late StreamSubscription<int> subscription;

    setUp(() {
      source = StreamController<int>();
      events = [];
      errors = [];
      subscription = source.stream
          .timeoutFirstEvent(timeLimit)
          .listen(events.add, onError: errors.add);
    });

    tearDown(() async {
      await subscription.cancel();
      // Never awaited: the source is cancelled before being done
      unawaited(source.close());
    });

    test('emits a TimeoutException when nothing comes in time', () async {
      await Future<void>.delayed(beforeTimeLimit);
      expect(errors, isEmpty);

      await Future<void>.delayed(afterTimeLimit);
      expect(errors, [isA<TimeoutException>()]);
    });

    test('still delivers a first event that comes after the timeout', () async {
      await Future<void>.delayed(afterTimeLimit);
      source.add(1);
      await Future<void>.delayed(Duration.zero);

      expect(events, [1]);
    });

    test('lets the stream stay silent after its first event', () async {
      source.add(1);
      await Future<void>.delayed(afterTimeLimit);

      expect(events, [1]);
      expect(errors, isEmpty);
    });

    test('passes a first error through without adding a timeout', () async {
      source.addError(StateError('boom'));
      await Future<void>.delayed(afterTimeLimit);

      expect(errors, [isA<StateError>()]);
    });

    test('stops the timer and the source when cancelled', () async {
      await subscription.cancel();
      await Future<void>.delayed(afterTimeLimit);

      expect(errors, isEmpty);
      expect(source.hasListener, false);
    });
  });
  group('timeoutFirstEvent while paused', () {
    const limit = Duration(seconds: 15);

    // Runs [body] with a fresh source and a subscription to its timed stream,
    // in fake time so the countdown is exact.
    void run(
      void Function(
        FakeAsync async,
        StreamController<int> source,
        StreamSubscription<int> subscription,
        List<int> events,
        List<Object> errors,
      ) body,
    ) {
      fakeAsync((async) {
        final source = StreamController<int>();
        final events = <int>[];
        final errors = <Object>[];
        final subscription = source.stream
            .timeoutFirstEvent(limit)
            .listen(events.add, onError: errors.add);
        body(async, source, subscription, events, errors);
        unawaited(subscription.cancel());
        unawaited(source.close());
      });
    }

    test('does not count the time of a pause before the first event', () {
      run((async, source, subscription, events, errors) {
        async.elapse(const Duration(seconds: 5));
        subscription.pause();
        async.elapse(const Duration(seconds: 60));
        expect(errors, isEmpty);

        subscription.resume();
        // 10 s were left
        async.elapse(const Duration(seconds: 9));
        expect(errors, isEmpty);
        async.elapse(const Duration(seconds: 2));
        expect(errors, [isA<TimeoutException>()]);
      });
    });

    test('delivers an event received during the pause without a timeout', () {
      run((async, source, subscription, events, errors) {
        async.elapse(const Duration(seconds: 5));
        subscription.pause();
        source.add(1);
        async.elapse(const Duration(seconds: 60));
        expect(events, isEmpty);

        subscription.resume();
        async.elapse(const Duration(minutes: 1));

        expect(events, [1]);
        expect(errors, isEmpty);
      });
    });

    test('keeps the remaining time across several pauses', () {
      run((async, source, subscription, events, errors) {
        async.elapse(const Duration(seconds: 5));
        subscription.pause();
        async.elapse(const Duration(seconds: 30));
        subscription.resume();
        async.elapse(const Duration(seconds: 5));
        subscription.pause();
        async.elapse(const Duration(seconds: 30));
        subscription.resume();

        // 5 s were left
        async.elapse(const Duration(seconds: 4));
        expect(errors, isEmpty);
        async.elapse(const Duration(seconds: 2));
        expect(errors, [isA<TimeoutException>()]);
      });
    });

    test('does not restart the countdown after the first event', () {
      run((async, source, subscription, events, errors) {
        source.add(1);
        async.elapse(const Duration(seconds: 1));
        subscription.pause();
        async.elapse(const Duration(seconds: 30));
        subscription.resume();
        async.elapse(const Duration(minutes: 1));

        expect(events, [1]);
        expect(errors, isEmpty);
      });
    });

    test('does not time out twice when the pause follows the timeout', () {
      run((async, source, subscription, events, errors) {
        async.elapse(limit + const Duration(seconds: 1));
        expect(errors, hasLength(1));

        subscription.pause();
        subscription.resume();
        async.elapse(const Duration(minutes: 1));

        expect(errors, hasLength(1));
      });
    });
  });
}
