/// Riverpod 3 retries a failing provider by default (up to 10 times, with a
/// growing delay). The app has always shown the error at once and retried
/// only when the user asks, so every scope and container opts out with this.
Duration? noRetry(int retryCount, Object error) => null;
