import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/supabase_wishlist_repository.dart';

import '../../../../fixtures/fake_data.dart';

/// JSON of a wishlist row as PostgREST returns it.
Map<String, dynamic> _wishlistRow({
  required int id,
  required int order,
  required String createdAt,
  String owner = 'romain',
  List<Map<String, dynamic>> collaborators = const [],
}) =>
    {
      'id': id,
      'created_at': createdAt,
      'name': 'List $id',
      'id_owner': owner,
      'color': '#FFFFFF',
      'order': order,
      'updated_by': owner,
      'updated_at': createdAt,
      'collaborators': collaborators,
    };

void main() {
  /// A client whose fake PostgREST answers with [respond], recording the
  /// requests.
  ({SupabaseClient client, List<http.Request> requests}) fakeClient(
    Object? Function(http.Request request) respond,
  ) {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        final body = respond(req);
        return body == null
            ? http.Response('', 204, request: req)
            : http.Response(
                jsonEncode(body),
                200,
                headers: {'content-type': 'application/json'},
                request: req,
              );
      }),
    );
    addTearDown(client.dispose);
    return (client: client, requests: requests);
  }

  group('getWishlistsByUser', () {
    test(
        'merges the owned and the collaborative wishlists in the order of the '
        'user', () async {
      final fake = fakeClient(
        (req) => switch (req.url.pathSegments.last) {
          'wishlists' => [
              _wishlistRow(id: 1, order: 0, createdAt: '2026-01-01T00:00:00Z'),
              _wishlistRow(id: 2, order: 2, createdAt: '2026-01-02T00:00:00Z'),
            ],
          'wishlist_collaborators' => [
              {
                'wishlist': {
                  // The owner's order (0) is not the collaborator's (1)
                  ..._wishlistRow(
                    id: 9,
                    order: 0,
                    owner: 'julie',
                    createdAt: '2026-01-03T00:00:00Z',
                  ),
                  'member_order': [
                    {'order': 1},
                  ],
                },
              },
            ],
          _ => throw StateError('unexpected ${req.url}'),
        },
      );

      final wishlists = await SupabaseWishlistRepository(fake.client)
          .getWishlistsByUser('romain');

      expect(wishlists.map((w) => w.id), [1, 9, 2]);
      expect(wishlists[1].viewerOrder, 1);
      expect(wishlists[1].order, 0);

      final collaborative = fake.requests.firstWhere(
        (r) => r.url.pathSegments.last == 'wishlist_collaborators',
      );
      expect(collaborative.url.queryParameters, {
        'select': 'wishlist:wishlists!inner(*,collaborators:'
            'wishlist_collaborators(id,wishlist_id,user_id,role,status,'
            'created_at,profile:profiles!'
            'wishlist_collaborators_user_id_fkey(id,pseudo,avatar_url)),'
            'member_order:wishlist_member_orders(order))',
        'user_id': 'eq.romain',
        'status': 'eq.accepted',
        'wishlist.deleted_at': 'is.null',
      });
    });

    test('keeps the oldest first for the same place', () async {
      final fake = fakeClient(
        (req) => switch (req.url.pathSegments.last) {
          'wishlists' => [
              _wishlistRow(id: 2, order: 0, createdAt: '2026-01-02T00:00:00Z'),
            ],
          _ => [
              {
                'wishlist': {
                  ..._wishlistRow(
                    id: 1,
                    order: 5,
                    createdAt: '2026-01-01T00:00:00Z',
                  ),
                  'member_order': [
                    {'order': 0},
                  ],
                },
              },
            ],
        },
      );

      final wishlists = await SupabaseWishlistRepository(fake.client)
          .getWishlistsByUser('romain');

      expect(wishlists.map((w) => w.id), [1, 2]);
    });
  });

  test(
      'a failing load keeps its own error, not a wrapper of both loads: the '
      'error screens still tell its kind', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        return req.url.pathSegments.last == 'wishlist_collaborators'
            ? http.Response(
                jsonEncode({'code': '42501', 'message': 'denied'}),
                403,
                headers: {'content-type': 'application/json'},
                request: req,
              )
            : http.Response(
                '[]',
                200,
                headers: {'content-type': 'application/json'},
                request: req,
              );
      }),
    );
    addTearDown(client.dispose);

    await expectLater(
      SupabaseWishlistRepository(client).getWishlistsByUser('romain'),
      throwsA(
        isA<AppException>()
            .having((e) => e.statusCode, 'statusCode', 42501)
            .having((e) => e.cause, 'cause', isA<PostgrestException>()),
      ),
    );
  });

  test(
      'the collaborative wishlists of another user, whose order is not '
      'readable, come after their own ones', () async {
    final fake = fakeClient(
      (req) => switch (req.url.pathSegments.last) {
        'wishlists' => [
            _wishlistRow(
              id: 2,
              order: 4,
              owner: 'julie',
              createdAt: '2026-01-02T00:00:00Z',
            ),
          ],
        _ => [
            {
              'wishlist': {
                ..._wishlistRow(
                  id: 1,
                  order: 0,
                  createdAt: '2026-01-01T00:00:00Z',
                ),
                'member_order': <Object>[],
              },
            },
          ],
      },
    );

    final wishlists = await SupabaseWishlistRepository(fake.client)
        .getPublicWishlistsByUser('julie');

    expect(wishlists.map((w) => w.id), [2, 1]);
    // The reader's own place would mean nothing in Julie's list
    final collaborative = fake.requests.firstWhere(
      (r) => r.url.pathSegments.last == 'wishlist_collaborators',
    );
    expect(
      collaborative.url.queryParameters['select'],
      isNot(contains('wishlist_member_orders')),
    );
  });

  test('getNbWishlistsByUser counts the collaborative wishlists too', () async {
    final fake = fakeClient((req) => null);
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        fake.requests.add(req);
        final total =
            req.url.pathSegments.last == 'wishlists' ? '0-1/2' : '0-0/1';
        return http.Response(
          '[]',
          200,
          headers: {
            'content-type': 'application/json',
            'content-range': total,
          },
          request: req,
        );
      }),
    );
    addTearDown(client.dispose);

    expect(
      await SupabaseWishlistRepository(client).getNbWishlistsByUser('julie'),
      3,
    );
    final collaborative = fake.requests.firstWhere(
      (r) => r.url.pathSegments.last == 'wishlist_collaborators',
    );
    expect(collaborative.url.queryParameters['status'], 'eq.accepted');
    expect(
      collaborative.url.queryParameters['wishlist.deleted_at'],
      'is.null',
    );
  });

  test('getPublicWishlistsByUser keeps the public collaborative ones',
      () async {
    final fake = fakeClient((req) => const <Object>[]);

    await SupabaseWishlistRepository(fake.client)
        .getPublicWishlistsByUser('julie');

    final collaborative = fake.requests.firstWhere(
      (r) => r.url.pathSegments.last == 'wishlist_collaborators',
    );
    expect(
      collaborative.url.queryParameters['wishlist.visibility'],
      'eq.public',
    );
    expect(collaborative.url.queryParameters['user_id'], 'eq.julie');
  });

  test('updateWishlistDetails only sends what a collaborator may change',
      () async {
    final fake = fakeClient(
      (req) => _wishlistRow(id: 1, order: 0, createdAt: '2026-01-01T00:00:00Z'),
    );

    await SupabaseWishlistRepository(fake.client).updateWishlistDetails(
      fakeWishlist1.copyWith(name: 'Crémaillère', iconUrl: 'gift'),
    );

    final update = fake.requests.single;
    expect(update.method, 'PATCH');
    expect(update.url.queryParameters['id'], 'eq.1');
    expect(
      (jsonDecode(update.body) as Map<String, dynamic>).keys,
      unorderedEquals(
        ['name', 'color', 'icon_url', 'updated_by', 'updated_at'],
      ),
    );
    expect(
      (jsonDecode(update.body) as Map<String, dynamic>)['name'],
      'Crémaillère',
    );
  });

  test('reorderWishlists saves the order in one call', () async {
    final fake = fakeClient((req) => null);

    await SupabaseWishlistRepository(fake.client).reorderWishlists([9, 1, 2]);

    final call = fake.requests.single;
    expect(call.method, 'POST');
    expect(call.url.pathSegments.last, 'reorder_my_wishlists');
    expect(jsonDecode(call.body), {
      'p_wishlist_ids': [9, 1, 2],
    });
  });
}
