import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/wish_contribution/supabase_wish_contribution_repository.dart';

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) answer;
  late SupabaseWishContributionRepository repository;

  setUp(() {
    requests = [];
    answer = (req) => http.Response('', 201, request: req);
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        return answer(req);
      }),
    );
    addTearDown(client.dispose);
    repository = SupabaseWishContributionRepository(client);
  });

  /// The write never reads the row back: its amount is not readable.
  void expectNoReadBack(http.Request request) {
    expect(request.url.queryParameters.containsKey('select'), isFalse);
    expect(
      request.headers['Prefer'] ?? '',
      isNot(contains('return=representation')),
    );
  }

  test('contribute inserts the listed columns', () async {
    await repository.contribute(wishId: 8, userId: 'me', amount: 40.5);

    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/rest/v1/wish_contributions');
    expect(jsonDecode(request.body), {
      'wish_id': 8,
      'user_id': 'me',
      'amount': 40.5,
    });
    expectNoReadBack(request);
  });

  test('updateAmount changes the amount of the user pledge only', () async {
    await repository.updateAmount(wishId: 8, userId: 'me', amount: 60);

    final request = requests.single;
    expect(request.method, 'PATCH');
    expect(jsonDecode(request.body), {'amount': 60});
    expect(request.url.queryParameters['wish_id'], 'eq.8');
    expect(request.url.queryParameters['user_id'], 'eq.me');
    expectNoReadBack(request);
  });

  test('withdraw deletes the user pledge', () async {
    await repository.withdraw(wishId: 8, userId: 'me');

    final request = requests.single;
    expect(request.method, 'DELETE');
    expect(request.url.queryParameters['wish_id'], 'eq.8');
    expect(request.url.queryParameters['user_id'], 'eq.me');
    expectNoReadBack(request);
  });

  test('a refused pledge carries its user message', () async {
    answer = (req) => http.Response(
          jsonEncode({
            'code': '23514',
            'message': 'group_gift_over_target',
            'details': null,
            'hint': null,
          }),
          400,
          headers: {'content-type': 'application/json'},
          request: req,
        );

    await expectLater(
      repository.contribute(wishId: 8, userId: 'me', amount: 2000),
      throwsA(
        isA<AppException>().having(
          (e) => e.userMessageKey,
          'userMessageKey',
          AppUserMessageKey.groupGiftOverTarget,
        ),
      ),
    );
  });
}
