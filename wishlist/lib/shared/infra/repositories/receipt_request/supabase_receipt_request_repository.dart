import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/keyed_realtime_streams.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository.dart';
import 'package:wishlist/shared/infra/utils/execute_safely.dart';
import 'package:wishlist/shared/models/receipt_request.dart';

class SupabaseReceiptRequestRepository implements ReceiptRequestRepository {
  SupabaseReceiptRequestRepository(this._client);

  final SupabaseClient _client;
  static const _tableName = 'receipt_requests';

  /// Reloads the pending list of the open stream, if any (set when the channel
  /// is built, which happens when the stream is created).
  Future<void> Function([Future<List<ReceiptRequest>> Function()?])?
      _reloadPending;

  late final _streams = KeyedRealtimeStreams(
    logTag: 'receipt_requests',
    isSocketConnected: () => _client.realtime.isConnected,
  );

  /// Builds, without subscribing it, a channel on the requests about the
  /// wishes of [userId]. Every event reloads: INSERT or UPDATE (a request
  /// sent, sent again, or answered from another device) and DELETE (withdrawn,
  /// or gone with its booking). The filter reduces traffic, it is not an
  /// access barrier: Realtime applies the SELECT policy of the table.
  RealtimeChannel _buildChannel(String userId, void Function() onChange) {
    return _client.channel('receipt_requests_owner_$userId').onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: _tableName,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'owner_id',
            value: userId,
          ),
          callback: (payload) => onChange(),
        );
  }

  Future<List<ReceiptRequest>> _fetchPending(String userId) {
    return executeSafely(
      () async {
        final rows = await _client
            .from(_tableName)
            .select('*, wishs(name, wishlist_id)')
            .eq('owner_id', userId)
            .isFilter('answer', null)
            .order('requested_at', ascending: false);
        return rows.map(ReceiptRequest.fromRow).toList();
      },
      errorMessage: 'Failed to load the receipt requests',
    );
  }

  @override
  Stream<List<ReceiptRequest>> watchPendingForOwner() {
    final currentUserId = _client.auth.currentUserNonNull.id;

    return _streams.watch<List<ReceiptRequest>>(
      'pending_$currentUserId',
      load: () => _fetchPending(currentUserId),
      channelBuilder: (reload) {
        _reloadPending = reload;
        return _buildChannel(currentUserId, reload);
      },
    );
  }

  @override
  Future<void> request(int wishId) {
    return executeSafely(
      () async {
        // Returns the id of the request, which the bookings reload anyway.
        await _client.rpc<dynamic>(
          'request_receipt_confirmation',
          params: {'p_wish_id': wishId},
        );
      },
      errorMessage: 'Failed to send the receipt request',
    );
  }

  @override
  Future<void> cancel(int wishId) {
    return executeSafely(
      () => _client.rpc<void>(
        'cancel_receipt_request',
        params: {'p_wish_id': wishId},
      ),
      errorMessage: 'Failed to withdraw the receipt request',
    );
  }

  @override
  Future<bool> answer(String id, {required bool received}) async {
    final answered = await executeSafely(
      () async {
        final result = await _client.rpc<dynamic>(
          'answer_receipt_request',
          params: {'p_id': id, 'p_received': received},
        );
        return result == true;
      },
      errorMessage: 'Failed to answer the receipt request',
    );
    // Reload now: the card and the badge must go even if Realtime is down.
    await _reloadPending?.call();
    return answered;
  }

  @override
  Future<void> dispose() {
    _reloadPending = null;
    return _streams.dispose();
  }
}
