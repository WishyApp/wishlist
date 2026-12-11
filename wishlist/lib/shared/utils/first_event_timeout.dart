import 'dart:async';

import 'package:clock/clock.dart';

/// Default time a screen waits for its first data before showing an error.
const firstEventTimeLimit = Duration(seconds: 15);

extension FirstEventTimeout<T> on Stream<T> {
  /// Emits a [TimeoutException] if the stream sends nothing (neither event nor
  /// error) within [timeLimit] after being listened to.
  ///
  /// Unlike [Stream.timeout], only the first event is awaited: a realtime
  /// stream can then stay silent as long as nothing changes. The stream is not
  /// closed on timeout, so a late first event still gets through.
  ///
  /// The countdown is suspended while the subscription is paused (Riverpod
  /// pauses the streams of a screen covered by another page) and resumes with
  /// the time that was left, so a first event buffered during the pause does
  /// not come after a false timeout.
  Stream<T> timeoutFirstEvent([Duration timeLimit = firstEventTimeLimit]) {
    late final StreamController<T> controller;
    StreamSubscription<T>? subscription;
    Timer? timer;
    // True until the first event, error or timeout; the countdown only runs
    // while it is true.
    var waitingFirstEvent = true;
    var remaining = timeLimit;
    final elapsed = clock.stopwatch();

    void startTimer() {
      elapsed
        ..reset()
        ..start();
      timer = Timer(remaining, () {
        waitingFirstEvent = false;
        controller.addError(
          TimeoutException('No event received', timeLimit),
        );
      });
    }

    void stopWaiting() {
      waitingFirstEvent = false;
      timer?.cancel();
    }

    controller = StreamController<T>(
      onListen: () {
        startTimer();
        subscription = listen(
          (event) {
            stopWaiting();
            controller.add(event);
          },
          onError: (Object error, StackTrace stackTrace) {
            stopWaiting();
            controller.addError(error, stackTrace);
          },
          onDone: () {
            stopWaiting();
            controller.close();
          },
        );
      },
      onPause: () {
        if (waitingFirstEvent) {
          timer?.cancel();
          remaining -= elapsed.elapsed;
          if (remaining < Duration.zero) {
            remaining = Duration.zero;
          }
        }
        subscription?.pause();
      },
      onResume: () {
        if (waitingFirstEvent) {
          startTimer();
        }
        subscription?.resume();
      },
      onCancel: () {
        timer?.cancel();
        return subscription?.cancel();
      },
    );

    return controller.stream;
  }
}
