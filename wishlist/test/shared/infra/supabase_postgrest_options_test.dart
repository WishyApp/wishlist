import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/supabase_postgrest_options.dart';

void main() {
  test('a failing read is not retried by the Supabase client', () async {
    var calls = 0;
    final client = SupabaseClient(
      'http://localhost',
      'anon-key',
      postgrestOptions: supabasePostgrestOptions,
      httpClient: MockClient.streaming((request, bodyStream) async {
        calls++;
        return http.StreamedResponse(
          Stream.value(utf8.encode('{"message":"unavailable"}')),
          503,
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);

    await expectLater(
      client.from('wishlist').select(),
      throwsA(isA<PostgrestException>()),
    );

    expect(calls, 1);
  });
}
