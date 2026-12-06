import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/receipt_request_repository.dart';
import 'package:wishlist/shared/infra/repositories/receipt_request/supabase_receipt_request_repository.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/models/receipt_request.dart';

final receiptRequestRepositoryProvider =
    Provider.autoDispose<ReceiptRequestRepository>((ref) {
  final repository = SupabaseReceiptRequestRepository(
    ref.watch(supabaseClientProvider),
  );

  ref.onDispose(repository.dispose);

  return repository;
});

/// Requests about the current user's wishes waiting for their answer (home
/// card, badge on the wish, buttons on the wish screen).
final pendingReceiptRequestsProvider =
    StreamProvider.autoDispose<List<ReceiptRequest>>((ref) {
  if (ref.watch(currentUserIdProvider) == null) {
    // Signed out: an empty value replaces the previous user's one.
    return Stream.value(const []);
  }
  return ref.watch(receiptRequestRepositoryProvider).watchPendingForOwner();
});
