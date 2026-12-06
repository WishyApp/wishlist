import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/supabase_receipt_request_repository.dart';

void main() {
  /// A repository on a fake PostgREST answering [body] with [status], and the
  /// requests it received.
  ({SupabaseReceiptRequestRepository repository, List<http.Request> requests})
      repositoryAnswering(Object? body, {int status = 200}) {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        return http.Response(
          jsonEncode(body),
          status,
          headers: {'content-type': 'application/json'},
          request: req,
        );
      }),
    );
    final repository = SupabaseReceiptRequestRepository(client);
    addTearDown(() async {
      await repository.dispose();
      await client.dispose();
    });
    return (repository: repository, requests: requests);
  }

  test('request calls request_receipt_confirmation with the wish', () async {
    final (:repository, :requests) = repositoryAnswering('request-1');

    await repository.request(7);

    expect(
      requests.single.url.path,
      '/rest/v1/rpc/request_receipt_confirmation',
    );
    expect(jsonDecode(requests.single.body), {'p_wish_id': 7});
  });

  test('cancel calls cancel_receipt_request with the wish', () async {
    final (:repository, :requests) = repositoryAnswering(null, status: 204);

    await repository.cancel(7);

    expect(requests.single.url.path, '/rest/v1/rpc/cancel_receipt_request');
    expect(jsonDecode(requests.single.body), {'p_wish_id': 7});
  });

  test('answer sends the answer and returns whether it was taken', () async {
    final taken = repositoryAnswering(true);
    final gone = repositoryAnswering(false);

    expect(await taken.repository.answer('r1', received: true), isTrue);
    expect(await gone.repository.answer('r1', received: false), isFalse);
    expect(
      taken.requests.single.url.path,
      '/rest/v1/rpc/answer_receipt_request',
    );
    expect(
      jsonDecode(taken.requests.single.body),
      {'p_id': 'r1', 'p_received': true},
    );
    expect(
      jsonDecode(gone.requests.single.body),
      {'p_id': 'r1', 'p_received': false},
    );
  });

  test('a refusal of the server carries its message key', () async {
    final (:repository, requests: _) = repositoryAnswering(
      {
        'code': '23514',
        'message': 'receipt_request_too_soon',
        'details': null,
        'hint': null,
      },
      status: 400,
    );

    await expectLater(
      repository.request(7),
      throwsA(
        isA<AppException>().having(
          (e) => e.userMessageKey,
          'userMessageKey',
          AppUserMessageKey.receiptRequestTooSoon,
        ),
      ),
    );
  });
}
