import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/arb/app_localizations_fr.dart';
import 'package:wishlist/modules/friends/view/infra/search_notifier.dart';
import 'package:wishlist/modules/friends/view/widgets/add_friend_bottom_sheet.dart';
import 'package:wishlist/modules/friends/view/widgets/user_pill.dart';
import 'package:wishlist/shared/models/app_user.dart';

import '../../../../fixtures/fake_data.dart';
import '../../../../fixtures/fake_providers.dart';
import '../../../../pump_app.dart';

class _TestSearchNotifier extends SearchNotifier {
  _TestSearchNotifier(super.ref);

  int searchCalls = 0;

  @override
  Future<void> search(String query) async => searchCalls++;

  // ignore: use_setters_to_change_properties
  void emit(AsyncValue<IList<AppUser>> value) => state = value;
}

void main() {
  testWidgets('shows a single error snackbar however often it rebuilds',
      (tester) async {
    late _TestSearchNotifier notifier;
    await tester.pumpApp(
      const AddFriendBottomSheet(),
      overrides: [
        searchProvider.overrideWith(
          (ref) => notifier = _TestSearchNotifier(ref),
        ),
      ],
    );

    final message = AppLocalizationsFr().genericError;
    notifier.emit(AsyncValue.error(Exception('boom'), StackTrace.empty));
    await tester.pump();
    await tester.pump();
    expect(find.text(message), findsOneWidget);

    // Still failing: more rebuilds, no second snackbar
    notifier.emit(AsyncValue.error(Exception('boom'), StackTrace.empty));
    await tester.pump();
    await tester.pump();
    expect(find.text(message), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('does not search after the sheet is closed mid-debounce',
      (tester) async {
    late _TestSearchNotifier notifier;
    final isOpen = ValueNotifier(true);
    addTearDown(isOpen.dispose);

    await tester.pumpApp(
      ValueListenableBuilder<bool>(
        valueListenable: isOpen,
        builder: (_, open, __) =>
            open ? const AddFriendBottomSheet() : const SizedBox.shrink(),
      ),
      overrides: [
        searchProvider.overrideWith(
          (ref) => notifier = _TestSearchNotifier(ref),
        ),
      ],
    );

    await tester.enterText(find.byType(TextField), 'bob');
    await tester.pump(const Duration(milliseconds: 100));

    // Closed before the 500 ms debounce elapsed
    isOpen.value = false;
    await tester.pump();
    // Riverpod disposes the autoDispose notifier on the frame after unmount
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(notifier.searchCalls, 0);
  });

  testWidgets('keeps the results and shows a thin bar while refreshing',
      (tester) async {
    late _TestSearchNotifier notifier;
    await tester.pumpApp(
      const AddFriendBottomSheet(),
      overrides: [
        supabaseClientOverride(),
        searchProvider.overrideWith(
          (ref) => notifier = _TestSearchNotifier(ref),
        ),
      ],
    );
    final results = AsyncData([fakeFriendAppUser1].toIList());

    notifier.emit(
      // ignore: invalid_use_of_internal_member
      const AsyncLoading<IList<AppUser>>().copyWithPrevious(results),
    );
    await tester.pump();

    expect(find.byType(UserPill), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    notifier.emit(results);
    await tester.pump();
    expect(find.byType(UserPill), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows the spinner when loading without results to keep',
      (tester) async {
    late _TestSearchNotifier notifier;
    await tester.pumpApp(
      const AddFriendBottomSheet(),
      overrides: [
        searchProvider.overrideWith(
          (ref) => notifier = _TestSearchNotifier(ref),
        ),
      ],
    );

    notifier.emit(const AsyncLoading());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
