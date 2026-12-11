import 'package:supabase_flutter/supabase_flutter.dart';

/// PostgREST client options of the app.
///
/// postgrest 2.9 silently retries failed GET/HEAD requests 3 times (after 1,
/// 2 then 4 s). Offline, every read would then take 7 s or more to fail, on
/// top of the retries the app already does itself (`isNetworkError` /
/// `isTransientServerError`). The built-in retry is disabled so a failure is
/// reported right away.
///
/// Needs supabase >= 2.16.6: before, these options were not applied to
/// `from()`.
const supabasePostgrestOptions = PostgrestClientOptions(retryEnabled: false);
