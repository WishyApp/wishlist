import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Removes from [event] what users typed that an exception may carry.
///
/// The `details` and `hint` of a [PostgrestException] can quote the row it
/// refused ("Failing row contains (...)", "Key (pseudo)=(...) already
/// exists"): wish name, description, link... `sendDefaultPii: false` does not
/// clean exception values, so they are rebuilt from `message` and `code`,
/// enough to tell an RLS refusal or a constraint apart.
SentryEvent scrubSentryEvent(SentryEvent event, Hint hint) {
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    final throwable = exception.throwable;
    if (throwable is PostgrestException &&
        (throwable.details != null || throwable.hint != null)) {
      exception.value = 'PostgrestException(message: ${throwable.message}, '
          'code: ${throwable.code})';
    }
  }
  return event;
}
