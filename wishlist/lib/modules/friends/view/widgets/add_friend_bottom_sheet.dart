import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/friends/view/infra/search_notifier.dart';
import 'package:wishlist/modules/friends/view/widgets/user_pill.dart';
import 'package:wishlist/modules/friends/view/widgets/user_search_bar.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';

class AddFriendBottomSheet extends ConsumerStatefulWidget {
  const AddFriendBottomSheet({super.key});

  @override
  ConsumerState<AddFriendBottomSheet> createState() =>
      _AddFriendBottomSheetState();
}

class _AddFriendBottomSheetState extends ConsumerState<AddFriendBottomSheet> {
  static const _refreshBarHeight = 4.0;

  final _searchBarController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _searchBarController.addListener(
      () => ref
          .read(searchProvider.notifier)
          .onQueryChanged(_searchBarController.text),
    );
  }

  @override
  void dispose() {
    _searchBarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProvider);

    // Once per failure: showing it from the error branch would stack a new
    // snackbar on every rebuild (keyboard, typing)
    ref.listen(searchProvider, (previous, next) {
      if (next.hasError && !(previous?.hasError ?? false)) {
        showGenericError(context, error: next.error);
      }
    });
    const paddingValue = 30.0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(paddingValue).copyWith(bottom: 0),
          child: Column(
            children: [
              UserSearchBar(
                controller: _searchBarController,
              ),
              const Gap(8),
              // Fixed height: the list doesn't jump when the bar shows up
              SizedBox(
                height: _refreshBarHeight,
                child: searchState.isRefreshing
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(
                          _refreshBarHeight / 2,
                        ),
                        child: const LinearProgressIndicator(
                          minHeight: _refreshBarHeight,
                        ),
                      )
                    : null,
              ),
              const Gap(8),
              searchState.when(
                loading: () => const CircularProgressIndicator(),
                error: (error, stackTrace) => const SizedBox.shrink(),
                data: (users) {
                  if (users.isEmpty) {
                    return Text(
                      context.l10n.noUserFound,
                    );
                  }
                  return Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: paddingValue),
                      itemBuilder: (context, index) => UserPill(
                        appUser: users[index],
                      ),
                      separatorBuilder: (context, index) => const Gap(4),
                      itemCount: users.length,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showAddFriendBottomSheet(BuildContext context) {
  showAppBottomSheet(
    context,
    body: const AddFriendBottomSheet(),
  );
}
