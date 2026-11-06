import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/utils/sentry_scrub.dart';

SentryEvent _eventFor(Object throwable) => SentryEvent(
      exceptions: [
        SentryException(
          type: throwable.runtimeType.toString(),
          value: throwable.toString(),
          throwable: throwable,
        ),
      ],
    );

void main() {
  group('scrubSentryEvent', () {
    test('drops the details and hint of a PostgrestException', () {
      const error = PostgrestException(
        message: 'new row for relation "wishs" violates check constraint "x"',
        code: '23514',
        details: 'Failing row contains (42, My secret wish, https://shop)',
        hint: 'Check (pseudo)=(alice)',
      );

      final value =
          scrubSentryEvent(_eventFor(error), Hint()).exceptions!.single.value!;

      expect(value, contains('violates check constraint "x"'));
      expect(value, contains('23514'));
      expect(value, isNot(contains('My secret wish')));
      expect(value, isNot(contains('alice')));
    });

    test('keeps a PostgrestException without details as is', () {
      const error = PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );

      final value =
          scrubSentryEvent(_eventFor(error), Hint()).exceptions!.single.value;

      expect(value, error.toString());
    });

    test('leaves other exceptions untouched', () {
      final error = StateError('boom');

      final value =
          scrubSentryEvent(_eventFor(error), Hint()).exceptions!.single.value;

      expect(value, error.toString());
    });

    test('accepts an event without exceptions', () {
      final event = SentryEvent(message: SentryMessage('hello'));

      expect(scrubSentryEvent(event, Hint()), same(event));
    });
  });
}
