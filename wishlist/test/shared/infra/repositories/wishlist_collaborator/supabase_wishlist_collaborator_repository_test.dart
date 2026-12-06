import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/wishlist_collaborator/supabase_wishlist_collaborator_repository.dart';

void main() {
  /// A client whose fake PostgREST answers a GET with [rows] and a function
  /// call with an empty body, or anything with [error] (status 400),
  /// recording the requests.
  ({SupabaseClient client, List<http.Request> requests}) fakeClient({
    List<Map<String, dynamic>> rows = const [],
    Map<String, dynamic>? error,
  }) {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        requests.add(req);
        if (error != null) {
          return http.Response(
            jsonEncode(error),
            400,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }
        return req.method == 'GET'
            ? http.Response(
                jsonEncode(rows),
                200,
                headers: {'content-type': 'application/json'},
                request: req,
              )
            : http.Response('', 204, request: req);
      }),
    );
    addTearDown(client.dispose);
    return (client: client, requests: requests);
  }

  void expectRpc(
    http.Request request,
    String function,
    Map<String, Object> params,
  ) {
    expect(request.method, 'POST');
    expect(request.url.pathSegments.last, function);
    expect(jsonDecode(request.body), params);
  }

  test('inviteCollaborators calls invite_collaborators', () async {
    final fake = fakeClient();
    await SupabaseWishlistCollaboratorRepository(fake.client)
        .inviteCollaborators(wishlistId: 3, userIds: ['julie', 'paul']);

    expectRpc(fake.requests.single, 'invite_collaborators', {
      'p_wishlist_id': 3,
      'p_user_ids': ['julie', 'paul'],
    });
  });

  test('respondToInvitation calls respond_to_invitation', () async {
    final fake = fakeClient();
    await SupabaseWishlistCollaboratorRepository(fake.client)
        .respondToInvitation(wishlistId: 3, accept: false);

    expectRpc(fake.requests.single, 'respond_to_invitation', {
      'p_wishlist_id': 3,
      'p_accept': false,
    });
  });

  test('removeCollaborator calls remove_collaborator', () async {
    final fake = fakeClient();
    await SupabaseWishlistCollaboratorRepository(fake.client)
        .removeCollaborator(wishlistId: 3, userId: 'julie');

    expectRpc(fake.requests.single, 'remove_collaborator', {
      'p_wishlist_id': 3,
      'p_user_id': 'julie',
    });
  });

  test('leaveWishlist calls leave_wishlist', () async {
    final fake = fakeClient();
    await SupabaseWishlistCollaboratorRepository(fake.client).leaveWishlist(3);

    expectRpc(fake.requests.single, 'leave_wishlist', {'p_wishlist_id': 3});
  });

  test('an error of the database function becomes an AppException', () async {
    final fake = fakeClient(
      error: {
        'code': 'P0001',
        'message': 'A wishlist has at most 10 members',
      },
    );

    await expectLater(
      SupabaseWishlistCollaboratorRepository(fake.client)
          .inviteCollaborators(wishlistId: 3, userIds: ['julie']),
      throwsA(isA<AppException>()),
    );
  });

  test('getPendingInvitations reads the invitations with wishlist and owner',
      () async {
    final fake = fakeClient(
      rows: [
        {
          'id': 'row-1',
          'wishlist_id': 3,
          'created_at': '2026-11-29T10:00:00Z',
          'wishlist': {
            'name': 'Crémaillère',
            'color': '#FFAA00',
            'icon_url': null,
            'id_owner': 'romain',
            'owner': {'pseudo': 'Romain', 'avatar_url': 'romain/a.webp'},
          },
        },
      ],
    );

    final invitations =
        await SupabaseWishlistCollaboratorRepository(fake.client)
            .getPendingInvitations('julie');

    final invitation = invitations.single;
    expect(invitation.wishlistId, 3);
    expect(invitation.wishlistName, 'Crémaillère');
    expect(invitation.ownerId, 'romain');
    expect(invitation.ownerPseudo, 'Romain');
    expect(invitation.ownerAvatarUrl, 'romain/a.webp');
    expect(invitation.createdAt, DateTime.utc(2026, 11, 29, 10));

    final query = fake.requests.single.url.queryParameters;
    expect(query['user_id'], 'eq.julie');
    expect(query['status'], 'eq.pending');
    expect(query['wishlist.deleted_at'], 'is.null');
    expect(query['order'], 'created_at.desc.nullslast');
  });
}
