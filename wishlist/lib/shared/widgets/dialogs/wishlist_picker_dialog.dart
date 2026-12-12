import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/wishlists_realtime_provider.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';
import 'package:wishlist/shared/widgets/dialogs/app_dialog.dart';
import 'package:wishlist/shared/widgets/wishlist_list_tile.dart';

/// Asks for a wishlist among the user's, then runs [onConfirm] with it while
/// the confirm button shows a spinner. Used to move, restore and copy wishes.
///
/// Only the wishlists [isEligible] accepts are offered. [initialWishlistId] is
/// preselected when eligible, the most recent eligible wishlist otherwise.
/// [emptyText] is shown, without a confirm button, when none is eligible.
Future<void> showWishlistPickerDialog(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmButtonLabel,
  required String emptyText,
  required bool Function(Wishlist wishlist, String? currentUserId) isEligible,
  required Future<void> Function(int targetWishlistId) onConfirm,
  int? initialWishlistId,
}) async {
  final selectedWishlistId = ValueNotifier<int?>(null);
  final isConfirmEnabled = ValueNotifier<bool>(false);
  final showConfirmButton = ValueNotifier<bool>(true);

  selectedWishlistId.addListener(() {
    isConfirmEnabled.value = selectedWishlistId.value != null;
  });

  await showAppDialog(
    context,
    title: title,
    content: _WishlistPickerDialogContent(
      isEligible: isEligible,
      initialWishlistId: initialWishlistId,
      selectedWishlistId: selectedWishlistId,
      showConfirmButton: showConfirmButton,
      description: description,
      emptyText: emptyText,
    ),
    confirmButtonLabel: confirmButtonLabel,
    isConfirmEnabled: isConfirmEnabled,
    showConfirmButton: showConfirmButton,
    onConfirm: () async {
      if (selectedWishlistId.value != null) {
        await onConfirm(selectedWishlistId.value!);
      }
    },
    onCancel: () {},
  );
}

class _WishlistPickerDialogContent extends ConsumerStatefulWidget {
  const _WishlistPickerDialogContent({
    required this.isEligible,
    required this.initialWishlistId,
    required this.selectedWishlistId,
    required this.showConfirmButton,
    required this.description,
    required this.emptyText,
  });

  final bool Function(Wishlist wishlist, String? currentUserId) isEligible;
  final int? initialWishlistId;
  final ValueNotifier<int?> selectedWishlistId;
  final ValueNotifier<bool> showConfirmButton;
  final String description;
  final String emptyText;

  @override
  ConsumerState<_WishlistPickerDialogContent> createState() =>
      _WishlistPickerDialogContentState();
}

class _WishlistPickerDialogContentState
    extends ConsumerState<_WishlistPickerDialogContent> {
  @override
  void initState() {
    super.initState();
    // Updates the dialog's notifiers when the list changes, not while building
    ref.listenManual(
      wishlistsRealtimeProvider,
      (_, next) {
        _syncWithWishlists(next.value);
      },
      fireImmediately: true,
    );
  }

  /// The wishlists offered: the same list for the preselection, the confirm
  /// button and the build, so the selection is always one that is shown.
  List<Wishlist> _eligible(List<Wishlist> wishlists) {
    final currentUserId = ref.read(currentUserIdProvider);
    return wishlists
        .where((wl) => widget.isEligible(wl, currentUserId))
        .toList();
  }

  void _syncWithWishlists(List<Wishlist>? wishlists) {
    if (wishlists == null) {
      return;
    }
    final availableWishlists = _eligible(wishlists);

    // Deferred: the notifiers drive dialog widgets built in the same frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      widget.showConfirmButton.value = availableWishlists.isNotEmpty;

      final selected = widget.selectedWishlistId.value;
      // The selected wishlist may have left the list (deleted, or no longer
      // eligible): choose again rather than confirm a hidden one
      if (selected != null &&
          !availableWishlists.any((wl) => wl.id == selected)) {
        widget.selectedWishlistId.value = null;
      }

      // Preselection: the given wishlist, or else the most recent one
      if (availableWishlists.isNotEmpty &&
          widget.selectedWishlistId.value == null) {
        final initial = availableWishlists
            .where((wl) => wl.id == widget.initialWishlistId)
            .firstOrNull;
        final mostRecent = availableWishlists.reduce(
          (a, b) => a.createdAt.isAfter(b.createdAt) ? a : b,
        );
        widget.selectedWishlistId.value = (initial ?? mostRecent).id;
      }
    });
  }

  Future<void> _showWishlistBottomSheet(
    BuildContext context,
    List<Wishlist> wishlists,
  ) async {
    final sortedWishlists = List<Wishlist>.from(wishlists)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    await showAppBottomSheet(
      context,
      expandToFillHeight: false,
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.l10n.selectWishlist,
                textAlign: TextAlign.center,
                style:
                    AppTextStyles.large.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: sortedWishlists.length,
                itemBuilder: (context, index) {
                  return WishlistListTile(
                    wishlist: sortedWishlists[index],
                    isSelected: widget.selectedWishlistId.value ==
                        sortedWishlists[index].id,
                    onTap: () {
                      widget.selectedWishlistId.value =
                          sortedWishlists[index].id;
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wishlistsAsync = ref.watch(wishlistsRealtimeProvider);

    return wishlistsAsync.when(
      data: (wishlists) {
        final availableWishlists = _eligible(wishlists);

        if (availableWishlists.isEmpty) {
          return Text(
            widget.emptyText,
            style: AppTextStyles.small.copyWith(
              color: AppColors.makara,
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.description,
              style: AppTextStyles.small.copyWith(
                color: AppColors.makara,
              ),
            ),
            const Gap(20),
            _WishlistSelector(
              selectedWishlistId: widget.selectedWishlistId,
              availableWishlists: availableWishlists,
              onTap: () =>
                  _showWishlistBottomSheet(context, availableWishlists),
            ),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => Text(
        l10n.errorLoadingWishlists,
        style: AppTextStyles.small.copyWith(
          color: AppColors.makara,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _WishlistSelector extends StatelessWidget {
  const _WishlistSelector({
    required this.selectedWishlistId,
    required this.availableWishlists,
    required this.onTap,
  });

  final ValueNotifier<int?> selectedWishlistId;
  final List<Wishlist> availableWishlists;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ValueListenableBuilder<int?>(
      valueListenable: selectedWishlistId,
      builder: (context, selected, _) {
        final selectedWishlist = selected == null
            ? null
            : availableWishlists.where((wl) => wl.id == selected).firstOrNull;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Ink(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.gainsboro),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedWishlist?.name ?? l10n.selectWishlist,
                      style: AppTextStyles.small.copyWith(
                        color: selectedWishlist != null
                            ? AppColors.darkGrey
                            : AppColors.makara,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: AppColors.darkGrey,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
