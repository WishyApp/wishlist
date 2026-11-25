import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/infra/crash_reports_consent.dart';

class _FakeTransaction extends Fake implements SentryTransaction {}

void main() {
  var closeCalls = 0;

  setUp(() => closeCalls = 0);

  Future<void> closeSentry() async => closeCalls++;

  group('filters', () {
    final event = SentryEvent(message: SentryMessage('boom'));
    final transaction = _FakeTransaction();

    test('hand events and transactions on while reports are on', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: closeSentry,
      );
      final scrubbed = SentryEvent(message: SentryMessage('scrubbed'));

      expect(
        await consent.eventFilter((_, __) => scrubbed)(event, Hint()),
        same(scrubbed),
      );
      expect(
        await consent.transactionFilter(transaction, Hint()),
        same(transaction),
      );
    });

    test('drop everything as soon as reports are turned off', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: closeSentry,
      );
      // Built at Sentry start, before the user changes their mind
      final eventFilter = consent.eventFilter((event, _) => event);
      final transactionFilter = consent.transactionFilter;

      await consent.setEnabled(enabled: false);

      expect(await eventFilter(event, Hint()), isNull);
      expect(await transactionFilter(transaction, Hint()), isNull);
    });

    test('never call the next filter once reports are off', () async {
      final consent = CrashReportsConsent(
        enabled: false,
        closeSentry: closeSentry,
      );
      var nextCalls = 0;

      await consent.eventFilter((event, _) {
        nextCalls++;
        return event;
      })(event, Hint());

      expect(nextCalls, 0);
    });
  });

  group('setEnabled', () {
    test('closes Sentry when reports are turned off, once', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: closeSentry,
      );

      await consent.setEnabled(enabled: false);
      await consent.setEnabled(enabled: false);

      expect(consent.isEnabled, isFalse);
      expect(closeCalls, 1);
    });

    test('does not close Sentry when reports are turned back on', () async {
      final consent = CrashReportsConsent(
        enabled: false,
        closeSentry: closeSentry,
      );

      await consent.setEnabled(enabled: true);

      expect(consent.isEnabled, isTrue);
      expect(closeCalls, 0);
    });

    test('stays off when Sentry fails to close', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: () async => throw StateError('native close failed'),
      );

      await consent.setEnabled(enabled: false);

      expect(consent.isEnabled, isFalse);
      expect(
        await consent.eventFilter((event, _) => event)(SentryEvent(), Hint()),
        isNull,
      );
    });
  });

  group('load', () {
    test('turns reports on by default', () async {
      SharedPreferences.setMockInitialValues({});

      final consent = await CrashReportsConsent.load();

      expect(consent.isEnabled, isTrue);
    });

    test('keeps the choice for the next launch', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await CrashReportsConsent.load();
      await first.setEnabled(enabled: false);

      final next = await CrashReportsConsent.load();

      expect(next.isEnabled, isFalse);
    });
  });

  group('resumesAtNextLaunch', () {
    test('false while Sentry runs since launch', () {
      final consent = CrashReportsConsent(enabled: true);
      expect(consent.resumesAtNextLaunch, isFalse);
    });

    test('false while off', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: closeSentry,
      );
      await consent.setEnabled(enabled: false);
      expect(consent.resumesAtNextLaunch, isFalse);
      expect(CrashReportsConsent(enabled: false).resumesAtNextLaunch, isFalse);
    });

    test('true once turned back on after Sentry was closed', () async {
      final consent = CrashReportsConsent(
        enabled: true,
        closeSentry: closeSentry,
      );
      await consent.setEnabled(enabled: false);
      await consent.setEnabled(enabled: true);
      expect(consent.resumesAtNextLaunch, isTrue);
    });

    test('true when turned on after a launch with reports off', () async {
      final consent = CrashReportsConsent(enabled: false);
      await consent.setEnabled(enabled: true);
      expect(consent.resumesAtNextLaunch, isTrue);
    });
  });
}
