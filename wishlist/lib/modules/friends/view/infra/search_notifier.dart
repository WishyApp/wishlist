import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/infra/utils/debouncer.dart';
import 'package:wishlist/shared/models/app_user.dart';

class SearchNotifier extends StateNotifier<AsyncValue<IList<AppUser>>> {
  SearchNotifier(this.ref) : super(const AsyncValue.data(IList.empty()));

  final Ref ref;
  final _debouncer = Debouncer(milliseconds: 500);
  String _lastQuery = '';
  // Bumped by every keystroke and search: a response only lands if nothing
  // newer happened while it was in flight
  int _generation = 0;

  /// Debounced entry point for the search field. Ignores calls that don't
  /// change the text (cursor moves and selections notify the controller too).
  void onQueryChanged(String query) {
    if (query == _lastQuery) {
      return;
    }
    _lastQuery = query;
    // Any response still in flight now belongs to an outdated text
    _generation++;
    _debouncer.run(() => search(query));
  }

  Future<void> search(String query) async {
    final generation = ++_generation;
    if (query.isEmpty) {
      state = const AsyncValue.data(IList.empty());
      return;
    }

    final previous = state;
    // Keeps the current results on screen while the next ones load, instead
    // of swapping the list for a spinner on every search. Nothing worth
    // keeping (first search, no result, error): plain loading.
    state = previous is AsyncData<IList<AppUser>> && previous.value.isNotEmpty
        // No public API keeps the previous value in a loading state.
        // ignore: invalid_use_of_internal_member
        ? const AsyncLoading<IList<AppUser>>().copyWithPrevious(previous)
        : const AsyncValue.loading();
    final result = await AsyncValue.guard(() async {
      final currentUserId =
          ref.read(supabaseClientProvider).auth.currentUserNonNull.id;
      final appUsers =
          await ref.read(userServiceProvider).searchUsersByEmailOrPseudo(query);
      return appUsers
          .where((appUser) => appUser.user.id != currentUserId)
          .toIList();
    });
    if (!_isCurrent(generation)) {
      return;
    }
    if (result.hasError) {
      // Lets the same text (a tap in the field) retry the failed search
      _lastQuery = '';
    }
    state = result;
  }

  // The provider is autoDispose: the sheet can close while a request is in
  // flight, and touching ref or state after that throws
  bool _isCurrent(int generation) => mounted && generation == _generation;

  @override
  void dispose() {
    _debouncer.cancel();
    super.dispose();
  }
}

final searchProvider = StateNotifierProvider.autoDispose<SearchNotifier,
    AsyncValue<IList<AppUser>>>((ref) {
  return SearchNotifier(ref);
});
