import 'package:supabase_flutter/supabase_flutter.dart';

/// PostgREST client options of the app.
///
/// postgrest 2.9 retries a failed GET/HEAD request (not POST, PATCH, DELETE
/// or rpc) up to 3 times by default, after 1, 2 then 4 s. A request is retried
/// on a network error, a timeout or a 503/520 response. Offline, every read
/// would then take 7 s to fail.
///
/// With `retryCount: 1`, a failed GET/HEAD is retried once, after 1 s: offline
/// a read fails in about 1 s, and a single transient 503/520 (a migration in
/// progress, a Cloudflare hiccup) is absorbed. `retryEnabled` stays true, so
/// the retry still applies to every read.
///
/// Needs supabase >= 2.16.6: before, these options were not applied to
/// `from()`.
const supabasePostgrestOptions = PostgrestClientOptions(retryCount: 1);
