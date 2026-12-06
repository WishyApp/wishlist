import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/user_completed_wish/supabase_user_completed_wish_repository.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/received_wishes_summary/received_wishes_summary.dart';

void main() {
  /// A client whose fake PostgREST answers every function call with an empty
  /// body, or with [error] (a PostgREST error body, status 400), recording the
  /// requests.
  ({SupabaseClient client, List<http.Request> requests}) fakeRpcClient({
    Map<String, dynamic>? error,
  }) {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        return error == null
            ? http.Response('', 204, request: req)
            : http.Response(
                jsonEncode(error),
                400,
                headers: {'content-type': 'application/json'},
                request: req,
              );
      }),
    );
    addTearDown(client.dispose);
    return (client: client, requests: requests);
  }

  /// [request] calls the database function [function] with [params].
  void expectRpc(
    http.Request request,
    String function,
    Map<String, Object> params,
  ) {
    expect(request.method, 'POST');
    expect(request.url.pathSegments.last, function);
    expect(jsonDecode(request.body), params);
  }

  // Writes go through database functions, which apply them to every member of
  // a collaborative wishlist (the user alone otherwise).
  test(
      'SupabaseUserCompletedWishRepository.markAsCompleted calls complete_wish '
      'with the quantity and the day', () async {
    final fake = fakeRpcClient();
    await SupabaseUserCompletedWishRepository(fake.client).markAsCompleted(
      userId: 'me',
      wishId: 7,
      fromWishlistId: 3,
      quantity: 2,
      completedAt: DateTime(2026, 3, 5),
    );

    expectRpc(fake.requests.single, 'complete_wish', {
      'p_wish_id': 7,
      'p_quantity': 2,
      'p_completed_at': '2026-03-05',
    });
  });

  test(
      'SupabaseUserCompletedWishRepository.updateCompletionDate calls '
      'update_completed_wish with the day', () async {
    final fake = fakeRpcClient();
    await SupabaseUserCompletedWishRepository(fake.client).updateCompletionDate(
      userId: 'me',
      wishId: 7,
      completedAt: DateTime(2025, 12, 24),
    );

    expectRpc(fake.requests.single, 'update_completed_wish', {
      'p_wish_id': 7,
      'p_completed_at': '2025-12-24',
    });
  });

  test(
      'SupabaseUserCompletedWishRepository.updateCompletedWishQuantity calls '
      'update_completed_wish with the quantity', () async {
    final fake = fakeRpcClient();
    await SupabaseUserCompletedWishRepository(fake.client)
        .updateCompletedWishQuantity(userId: 'me', wishId: 7, newQuantity: 2);

    expectRpc(fake.requests.single, 'update_completed_wish', {
      'p_wish_id': 7,
      'p_quantity': 2,
    });
  });

  test(
      'SupabaseUserCompletedWishRepository.unmarkAsCompleted calls '
      'uncomplete_wish', () async {
    final fake = fakeRpcClient();
    await SupabaseUserCompletedWishRepository(fake.client)
        .unmarkAsCompleted(userId: 'me', wishId: 7);

    expectRpc(fake.requests.single, 'uncomplete_wish', {'p_wish_id': 7});
  });

  test(
      'SupabaseUserCompletedWishRepository.updateCompletedWishQuantity fails '
      'on a completed wish that is gone', () async {
    final fake = fakeRpcClient(
      error: {
        'code': 'P0001',
        'message': 'Completed wish not found for current user',
      },
    );

    await expectLater(
      SupabaseUserCompletedWishRepository(fake.client)
          .updateCompletedWishQuantity(userId: 'me', wishId: 7, newQuantity: 2),
      throwsA(isA<AppException>()),
    );
  });

  group('SupabaseUserCompletedWishRepository.getCompletedWishesByUser', () {
    /// The received wishes PostgREST sends back: one, from a wishlist with
    /// the [collaborators] embedded and the computed
    /// [hasAcceptedCollaborators].
    Future<(CompletedWishWithDetails, http.Request)> completedWish({
      List<Map<String, dynamic>> collaborators = const [],
      bool hasAcceptedCollaborators = false,
    }) async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: MockClient((req) async {
          requests.add(req);
          return http.Response(
            jsonEncode([
              {
                'completed_at': '2026-03-05',
                'quantity': 1,
                'completed_by': 'julie',
                'wishs': {
                  'id': 7,
                  'created_at': '2026-01-01T10:00:00Z',
                  'name': 'Kindle',
                  'description': '',
                  'quantity': 1,
                  'wishlist_id': 3,
                  'updated_by': 'me',
                  'updated_at': '2026-01-01T10:00:00Z',
                  'taken_by_user': <Map<String, dynamic>>[],
                  'wishlist': {
                    'name': 'Noël',
                    'deleted_at': null,
                    'id_owner': 'alice',
                    'profiles': {'pseudo': 'Alice', 'avatar_url': null},
                    'collaborators': collaborators,
                    'has_accepted_collaborators': hasAcceptedCollaborators,
                  },
                },
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);

      final result = await SupabaseUserCompletedWishRepository(client)
          .getCompletedWishesByUser('me');
      return (result.single, requests.single);
    }

    test('reads the day of completion, the last completed first', () async {
      final (wish, request) = await completedWish(
        collaborators: [
          {'status': 'pending'},
          {'status': 'accepted'},
        ],
        hasAcceptedCollaborators: true,
      );

      expect(wish.completedAt, DateTime(2026, 3, 5));
      expect(wish.completedBy, 'julie');
      expect(wish.isFromCollaborativeWishlist, isTrue);
      expect(wish.isFromWishlistWithCollaborators, isTrue);
      expect(
        request.url.queryParameters['order'],
        'completed_at.desc.nullslast,created_at.desc.nullslast',
      );
      expect(
        request.url.queryParameters['select'],
        contains('has_accepted_collaborators'),
      );
    });

    // A former member no longer reads the collaborators of the wishlist: the
    // database tells that it still has accepted ones.
    test("keeps a former member's received wish collaborative", () async {
      final (wish, _) = await completedWish(hasAcceptedCollaborators: true);

      expect(wish.isFromCollaborativeWishlist, isTrue);
      expect(wish.isFromWishlistWithCollaborators, isFalse);
    });

    test('is not collaborative with pending collaborators only', () async {
      final (wish, _) = await completedWish(
        collaborators: [
          {'status': 'pending'},
        ],
      );

      expect(wish.isFromCollaborativeWishlist, isFalse);
      expect(wish.isFromWishlistWithCollaborators, isTrue);
    });
  });

  group('SupabaseUserCompletedWishRepository.getReceivedWishesSummary', () {
    /// [rows] is what PostgREST sends back (the page asked for) and [total]
    /// the exact count of its Content-Range header.
    Future<(ReceivedWishesSummary, List<http.Request>)> summary(
      List<Map<String, dynamic>> rows, {
      required int total,
    }) async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: MockClient((req) async {
          requests.add(req);
          return http.Response(
            jsonEncode(rows),
            200,
            headers: {
              'content-type': 'application/json',
              'content-range':
                  rows.isEmpty ? '*/$total' : '0-${rows.length - 1}/$total',
            },
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);

      final result = await SupabaseUserCompletedWishRepository(client)
          .getReceivedWishesSummary('me');
      return (result, requests);
    }

    test('gives the exact count, beyond the rows downloaded', () async {
      final (result, requests) = await summary(
        [
          {'completed_at': '2026-03-05', 'wishs': <String, dynamic>{}},
        ],
        total: 1500,
      );

      expect(result.count, 1500);
      expect(result.latestCompletedAt, DateTime(2026, 3, 5));
      final request = requests.single;
      expect(request.headers['Prefer'], contains('count=exact'));
      // Only the latest row is downloaded, not every received wish
      final query = request.url.queryParameters;
      expect(query['limit'], '1');
      expect(query['user_id'], 'eq.me');
      expect(query['order'], 'completed_at.desc.nullslast');
      // The same inner joins as the full list, so the same rows are counted
      expect(query['select'], contains('wishs!inner'));
      expect(query['select'], contains('wishlists!inner'));
      expect(query['select'], contains('profiles!inner'));
    });

    test('is empty without any row', () async {
      final (result, _) = await summary([], total: 0);

      expect(result, const ReceivedWishesSummary.empty());
      expect(result.latestCompletedAt, isNull);
    });
  });
}
