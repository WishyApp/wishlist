import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/supabase_postgrest_options.dart';

void main() {
  late int calls;

  /// A client whose http layer answers [status] to every request.
  SupabaseClient clientAnswering(int status) {
    calls = 0;
    final client = SupabaseClient(
      'http://localhost',
      'anon-key',
      postgrestOptions: supabasePostgrestOptions,
      httpClient: MockClient.streaming((request, bodyStream) async {
        calls++;
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(status == 200 ? '[]' : '{"message":"unavailable"}'),
          ),
          status,
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return client;
  }

  test('a read answered 200 is sent once', () async {
    await clientAnswering(200).from('wishlist').select();

    expect(calls, 1);
  });

  test('a read failing with a persistent 503 is retried once', () async {
    await expectLater(
      clientAnswering(503).from('wishlist').select(),
      throwsA(isA<PostgrestException>()),
    );

    expect(calls, 2);
  });
}
