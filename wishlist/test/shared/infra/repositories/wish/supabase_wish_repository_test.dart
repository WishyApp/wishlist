import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/repositories/wish/supabase_wish_repository.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/receipt_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/utils/optional.dart';

import '../../../../fixtures/mock_supabase.dart';

class MockSupabaseStorageClient extends Mock implements SupabaseStorageClient {}

class MockStorageFileApi extends Mock implements StorageFileApi {}

void main() {
  group('wishImageStoragePath', () {
    test('prefixes the path with the user id', () {
      expect(
        wishImageStoragePath(
          userId: 'user-1',
          wishId: 42,
          fileName: 'wish_image_1.webp',
        ),
        'user-1/42/wish_image_1.webp',
      );
    });
  });

  group('SupabaseWishRepository.uploadWishImage', () {
    test('uploads under <userId>/<wishId>/<fileName>', () async {
      final client = MockSupabaseClient();
      final storage = MockSupabaseStorageClient();
      final bucket = MockStorageFileApi();
      final data = Uint8List.fromList([1, 2, 3]);

      when(() => client.storage).thenReturn(storage);
      when(() => storage.from('wish-images')).thenReturn(bucket);
      when(
        () => bucket.uploadBinary('user-1/42/wish_image_1.webp', data),
      ).thenAnswer((_) async => 'wish-images/ignored');

      final path = await SupabaseWishRepository(client).uploadWishImage(
        userId: 'user-1',
        wishId: 42,
        imageData: data,
        fileName: 'wish_image_1.webp',
      );

      expect(path, 'user-1/42/wish_image_1.webp');
      verify(
        () => bucket.uploadBinary('user-1/42/wish_image_1.webp', data),
      ).called(1);
    });
  });

  group('SupabaseWishRepository.getBookedWishesByUser', () {
    const ownerId = 'owner-1';

    Map<String, dynamic> booking({
      required int quantity,
      required List<Map<String, dynamic>> receipts,
    }) =>
        {
          'quantity': 1,
          'wishs': {
            'id': 7,
            'created_at': '2026-10-01T10:00:00Z',
            'name': 'Kindle',
            'description': '',
            'quantity': quantity,
            'wishlist_id': 3,
            'updated_by': ownerId,
            'updated_at': '2026-10-01T10:00:00Z',
            'taken_by_user': <Map<String, dynamic>>[],
            'user_completed_wishs': receipts,
            'wishlists': {
              'name': 'Noël',
              'id_owner': ownerId,
              'profiles': {'pseudo': 'Alice', 'avatar_url': null},
            },
          },
        };

    /// Runs the query against a fake PostgREST answering [rows] for the
    /// bookings, [contributionRows] for the pledges and [progressRows] for
    /// get_group_gift_progress. [request] is the bookings query.
    Future<
        ({
          http.Request request,
          List<http.Request> requests,
          List<BookedWishWithDetails> result,
        })> fetch(
      List<Map<String, dynamic>> rows, {
      List<Map<String, dynamic>> contributionRows = const [],
      List<Map<String, dynamic>> progressRows = const [],
    }) async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: MockClient((req) async {
          requests.add(req);
          final body = switch (req.url.path) {
            '/rest/v1/wish_taken_by_user' => rows,
            '/rest/v1/wish_contributions' => contributionRows,
            '/rest/v1/rpc/get_group_gift_progress' => progressRows,
            _ => throw StateError('Unexpected request ${req.url}'),
          };
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);

      final result =
          await SupabaseWishRepository(client).getBookedWishesByUser('me');
      return (
        request: requests
            .firstWhere((r) => r.url.path == '/rest/v1/wish_taken_by_user'),
        requests: requests,
        result: result.toList(),
      );
    }

    test('embeds the receipts of the booked wishes', () async {
      final (:request, requests: _, result: _) = await fetch([]);

      expect(
        request.url.queryParameters['select'],
        contains('user_completed_wishs(user_id,quantity,updated_at)'),
      );
    });

    test('embeds the receipt request of each booking', () async {
      final (:request, requests: _, result: _) = await fetch([]);

      expect(
        request.url.queryParameters['select'],
        contains('receipt_requests(*)'),
      );
    });

    group('reads the receipt request of the booking', () {
      const requestRow = {
        'id': 'request-1',
        'booker_id': 'me',
        'wish_id': 7,
        'owner_id': ownerId,
        'booker_pseudo': 'Bob',
        'owner_pseudo': 'Alice',
        'requested_at': '2026-12-01T09:00:00Z',
        'answer': 'received',
        'answered_at': '2026-12-02T09:00:00Z',
      };

      test('embedded as an object', () async {
        final (request: _, requests: _, :result) = await fetch([
          {
            ...booking(quantity: 2, receipts: []),
            'receipt_requests': requestRow,
          },
        ]);

        final bookedWish = result.single;
        expect(bookedWish.receiptRequest?.id, 'request-1');
        expect(bookedWish.receiptRequest?.answer, ReceiptAnswer.received);
        // Confirmed by the owner: given, even without a receipt
        expect(bookedWish.isGiven, isTrue);
      });

      test('embedded as a list', () async {
        final (request: _, requests: _, :result) = await fetch([
          {
            ...booking(quantity: 2, receipts: []),
            'receipt_requests': [requestRow],
          },
        ]);

        expect(result.single.receiptRequest?.id, 'request-1');
      });

      test('none', () async {
        final (request: _, requests: _, :result) = await fetch([
          {
            ...booking(quantity: 2, receipts: []),
            'receipt_requests': null,
          },
          {
            ...booking(quantity: 2, receipts: []),
            'receipt_requests': <Map<String, dynamic>>[],
          },
        ]);

        expect(result.map((b) => b.receiptRequest), [null, null]);
      });
    });

    test("reads the owner's receipt only", () async {
      final (request: _, requests: _, :result) = await fetch([
        booking(
          quantity: 1,
          receipts: [
            {
              'user_id': 'someone-else',
              'quantity': 1,
              'updated_at': '2026-10-02T08:00:00Z',
            },
            {
              'user_id': ownerId,
              'quantity': 1,
              'updated_at': '2026-10-05T08:00:00Z',
            },
          ],
        ),
      ]);

      final bookedWish = result.single;
      expect(bookedWish.receivedQuantity, 1);
      expect(bookedWish.receivedAt, DateTime.utc(2026, 10, 5, 8));
      expect(bookedWish.isGiven, isTrue);
    });

    test('a wish received by someone else only is not given', () async {
      final (request: _, requests: _, :result) = await fetch([
        booking(
          quantity: 1,
          receipts: [
            {
              'user_id': 'someone-else',
              'quantity': 1,
              'updated_at': '2026-10-02T08:00:00Z',
            },
          ],
        ),
      ]);

      final bookedWish = result.single;
      expect(bookedWish.receivedQuantity, 0);
      expect(bookedWish.receivedAt, isNull);
      expect(bookedWish.isGiven, isFalse);
    });

    group('pledges', () {
      Map<String, dynamic> pledge({
        required String createdAt,
        List<Map<String, dynamic>> receipts = const [],
      }) {
        final row = booking(quantity: 1, receipts: receipts);
        final wish = {
          ...row['wishs'] as Map<String, dynamic>,
          'id': 8,
          'name': 'Vélo',
          'price': 1250,
          'funding_mode': 'group_gift',
        };
        return {'id': 'pledge-1', 'created_at': createdAt, 'wishs': wish};
      }

      const progress = {
        'wish_id': 8,
        'contributed': 850,
        'contributors': 3,
        'my_amount': 40,
      };

      test('reads the pledges with listed columns, never their amount',
          () async {
        final (request: _, :requests, result: _) = await fetch([]);

        final pledges = requests
            .singleWhere((r) => r.url.path == '/rest/v1/wish_contributions');
        final select = pledges.url.queryParameters['select']!;
        expect(select, startsWith('id,created_at,wishs!inner('));
        expect(select, isNot(contains('amount')));
        expect(pledges.url.queryParameters['user_id'], 'eq.me');
      });

      test('no progress call without a pledge', () async {
        final (request: _, :requests, result: _) = await fetch([]);

        expect(
          requests.map((r) => r.url.path),
          isNot(contains('/rest/v1/rpc/get_group_gift_progress')),
        );
      });

      test('reads the amount of a pledge from the progress', () async {
        final (request: _, :requests, :result) = await fetch(
          [],
          contributionRows: [pledge(createdAt: '2026-10-03T10:00:00Z')],
          progressRows: [progress],
        );

        final rpc = requests.singleWhere(
          (r) => r.url.path == '/rest/v1/rpc/get_group_gift_progress',
        );
        expect(jsonDecode(rpc.body), {
          'p_wish_ids': [8],
        });
        final entry = result.single;
        expect(entry.isContribution, isTrue);
        expect(entry.contributionAmount, 40);
        expect(entry.bookedQuantity, 1);
        expect(entry.wish.isGroupGift, isTrue);
        expect(entry.wish.groupGiftProgress?.contributed, 850);
        expect(entry.isGiven, isFalse);
      });

      test('a pledge on a received wish is given', () async {
        final (request: _, requests: _, :result) = await fetch(
          [],
          contributionRows: [
            pledge(
              createdAt: '2026-10-03T10:00:00Z',
              receipts: [
                {
                  'user_id': ownerId,
                  'quantity': 1,
                  'updated_at': '2026-10-05T08:00:00Z',
                },
              ],
            ),
          ],
          progressRows: [progress],
        );

        expect(result.single.isGiven, isTrue);
      });

      test('bookings and pledges are mixed, newest first', () async {
        final (request: _, requests: _, :result) = await fetch(
          [
            {
              ...booking(quantity: 1, receipts: []),
              'created_at': '2026-10-04T10:00:00Z',
            },
            {
              ...booking(quantity: 1, receipts: []),
              'created_at': '2026-10-02T10:00:00Z',
            },
          ],
          contributionRows: [pledge(createdAt: '2026-10-03T10:00:00Z')],
          progressRows: [progress],
        );

        expect(result.map((b) => b.isContribution), [false, true, false]);
      });
    });
  });

  group('SupabaseWishRepository group gift progress', () {
    Map<String, dynamic> wishRow(int id, {String mode = 'booking'}) => {
          'id': id,
          'created_at': '2026-10-01T10:00:00Z',
          'name': 'Wish $id',
          'description': '',
          'price': 1250,
          'quantity': 1,
          'wishlist_id': 3,
          'updated_by': 'owner-1',
          'updated_at': '2026-10-01T10:00:00Z',
          'funding_mode': mode,
          'taken_by_user': <Map<String, dynamic>>[],
          'contributions': [
            if (mode == 'group_gift')
              {
                'id': 'pledge-$id',
                'user_id': 'friend-1',
                'created_at': '2026-10-02T10:00:00Z',
                'profiles': {'pseudo': 'Alice', 'avatar_url': null},
              },
          ],
        };

    /// A fake PostgREST answering [wishes] (a list, or one object) for the
    /// wishes and [progressRows] for get_group_gift_progress.
    (SupabaseWishRepository, List<http.Request>) repository(
      Object wishes, {
      List<Map<String, dynamic>> progressRows = const [],
    }) {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: MockClient((req) async {
          requests.add(req);
          final body = switch (req.url.path) {
            '/rest/v1/wishs' => wishes,
            '/rest/v1/rpc/get_group_gift_progress' => progressRows,
            _ => throw StateError('Unexpected request ${req.url}'),
          };
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);
      return (SupabaseWishRepository(client), requests);
    }

    test('embeds the pledges with listed columns and their profile', () async {
      final (repo, requests) = repository([wishRow(1)]);

      await repo.getWishsFromWishlist(3);

      final select = requests.single.url.queryParameters['select']!;
      expect(
        select,
        contains(
          'contributions:wish_contributions(id,user_id,created_at,'
          'profiles(pseudo,avatar_url))',
        ),
      );
      expect(select, isNot(contains('amount')));
    });

    test('no progress call without a group gift', () async {
      final (repo, requests) = repository([wishRow(1)]);

      final wishes = await repo.getWishsFromWishlist(3);

      expect(requests, hasLength(1));
      expect(wishes.single.groupGiftProgress, isNull);
    });

    test('merges the progress of the group gifts', () async {
      final (repo, requests) = repository(
        [wishRow(1), wishRow(2, mode: 'group_gift')],
        progressRows: [
          {
            'wish_id': 2,
            'contributed': 850,
            'contributors': 1,
            'my_amount': null,
          },
        ],
      );

      final wishes = await repo.getWishsFromWishlist(3);

      final rpc = requests.last;
      expect(rpc.url.path, '/rest/v1/rpc/get_group_gift_progress');
      expect(jsonDecode(rpc.body), {
        'p_wish_ids': [2],
      });
      expect(wishes.first.groupGiftProgress, isNull);
      final groupGift = wishes.last;
      expect(groupGift.groupGiftRatio, closeTo(0.68, 1e-9));
      expect(groupGift.contributions.single.userPseudo, 'Alice');
    });

    test('hidden progress stays hidden', () async {
      final (repo, _) = repository(
        wishRow(2, mode: 'group_gift'),
        progressRows: [
          {
            'wish_id': 2,
            'contributed': null,
            'contributors': null,
            'my_amount': null,
          },
        ],
      );

      final wish = await repo.getWishById(2);

      expect(wish.groupGiftProgress?.isHidden, isTrue);
      expect(wish.groupGiftRatio, isNull);
    });

    test('a saved wish stays saved when its progress cannot be read', () async {
      final reported = <Object>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: MockClient((req) async {
          if (req.url.path == '/rest/v1/rpc/get_group_gift_progress') {
            return http.Response(
              jsonEncode({'code': 'PGRST000', 'message': 'unavailable'}),
              503,
              headers: {'content-type': 'application/json'},
              request: req,
            );
          }
          return http.Response(
            jsonEncode(wishRow(2, mode: 'group_gift')),
            200,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);
      final repo = SupabaseWishRepository(
        client,
        reportError: (error, _) => reported.add(error),
      );
      const known = GroupGiftProgress(
        contributed: 850,
        contributors: 1,
      );
      final edited = Wish.fromJson(wishRow(2, mode: 'group_gift')).copyWith(
        groupGiftProgress: const Optional.value(known),
      );

      final saved = await repo.updateWish(edited);

      expect(saved.id, 2);
      expect(saved.groupGiftProgress, known);
      expect(reported, hasLength(1));
    });
  });

  test('a failed load of the booked wishes keeps its PostgREST error',
      () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: MockClient((req) async {
        if (req.url.path == '/rest/v1/wish_contributions') {
          return http.Response(
            jsonEncode({'code': '57014', 'message': 'canceling statement'}),
            500,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }
        return http.Response(
          '[]',
          200,
          headers: {'content-type': 'application/json'},
          request: req,
        );
      }),
    );
    addTearDown(client.dispose);

    await expectLater(
      SupabaseWishRepository(client).getBookedWishesByUser('me'),
      throwsA(
        isA<AppException>().having(
          (e) => e.cause,
          'cause',
          isA<PostgrestException>(),
        ),
      ),
    );
  });
}
