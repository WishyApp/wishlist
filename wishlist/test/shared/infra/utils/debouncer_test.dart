import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/infra/utils/debouncer.dart';

void main() {
  test('runs only the last action once the delay has elapsed', () {
    fakeAsync((async) {
      final debouncer = Debouncer(milliseconds: 500);
      final calls = <int>[];

      debouncer
        ..run(() => calls.add(1))
        ..run(() => calls.add(2));
      async.elapse(const Duration(milliseconds: 499));
      expect(calls, isEmpty);

      async.elapse(const Duration(milliseconds: 1));
      expect(calls, [2]);
    });
  });

  test('cancel drops the pending action', () {
    fakeAsync((async) {
      final debouncer = Debouncer(milliseconds: 500);
      var called = false;

      debouncer
        ..run(() => called = true)
        ..cancel();
      async.elapse(const Duration(seconds: 1));

      expect(called, isFalse);
    });
  });

  test('cancel without a pending action is a no-op', () {
    expect(() => Debouncer(milliseconds: 500).cancel(), returnsNormally);
  });

  test('still runs an action scheduled after a cancel', () {
    fakeAsync((async) {
      final debouncer = Debouncer(milliseconds: 500);
      final calls = <int>[];

      debouncer
        ..run(() => calls.add(1))
        ..cancel()
        ..run(() => calls.add(2));
      async.elapse(const Duration(milliseconds: 500));

      expect(calls, [2]);
    });
  });
}
