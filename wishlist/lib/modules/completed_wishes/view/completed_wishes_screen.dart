import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/completed_wishes/view/widgets/completed_wish_image.dart';
import 'package:wishlist/modules/completed_wishes/view/widgets/completed_wish_options_bottom_sheet.dart';
import 'package:wishlist/modules/completed_wishes/view/widgets/completed_wish_sort_bottom_sheet.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/shared/infra/completed_wishes_realtime_provider.dart';
import 'package:wishlist/shared/models/completed_wish_sort_type.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/wish/wish_sort_type.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/page_layout_error/page_layout_error.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/retry_providers_extension.dart';
import 'package:wishlist/shared/utils/string_utils.dart';
import 'package:wishlist/shared/widgets/animated_list_view.dart';
import 'package:wishlist/shared/widgets/page_layout.dart';
import 'package:wishlist/shared/widgets/search_bar/app_search_bar.dart';

class CompletedWishesScreen extends ConsumerStatefulWidget {
  const CompletedWishesScreen({super.key, this.userId});

  /// The user whose completed wishes are shown, read-only: the current user's
  /// ones, whose date and quantity can be changed and which can be
  /// uncompleted, when null.
  final String? userId;

  @override
  ConsumerState<CompletedWishesScreen> createState() =>
      _CompletedWishesScreenState();
}

class _CompletedWishesScreenState extends ConsumerState<CompletedWishesScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  CompletedWishSort _sort = const CompletedWishSort(
    type: CompletedWishSortType.completedAt,
    order: SortOrder.descending,
  );

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final normalized = normalizeString(_searchController.text);
    if (_searchQuery != normalized) {
      setState(() => _searchQuery = normalized);
    }
  }

  void _clearFocus() {
    FocusScope.of(context).requestFocus(FocusNode());
  }

  List<CompletedWishWithDetails> _filterAndSort(
    List<CompletedWishWithDetails> items,
  ) {
    var result = items;
    if (_searchQuery.isNotEmpty) {
      result = result.where((item) {
        return normalizeString(item.wish.name).contains(_searchQuery) ||
            normalizeString(item.fromWishlistName).contains(_searchQuery);
      }).toList();
    }
    result = List.of(result);
    switch (_sort.type) {
      case CompletedWishSortType.alphabetical:
        result.sort((a, b) {
          final cmp =
              a.wish.name.toLowerCase().compareTo(b.wish.name.toLowerCase());
          return _sort.order == SortOrder.ascending ? cmp : -cmp;
        });
      case CompletedWishSortType.completedAt:
        // The list comes sorted by the repository, the last received first
        // (the same day: the last one first completed first)
        if (_sort.order == SortOrder.ascending) {
          result = result.reversed.toList();
        }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final userId = widget.userId;
    final completedWishesProvider = userId == null
        ? completedWishesRealtimeProvider
        : completedWishesByUserRealtimeProvider(userId);
    final completedWishesAsync = ref.watch(completedWishesProvider);

    return PageLayout(
      title: l10n.completedWishesScreenTitle,
      padding: EdgeInsets.zero,
      child: completedWishesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => PageLayoutError(
          error: error,
          onRetry: () => ref.retryFailed([completedWishesProvider]),
          isRetrying: ref.isRetryingAny([completedWishesProvider]),
        ),
        data: (completedWishes) {
          if (completedWishes.isEmpty) {
            return Center(
              child: Text(
                l10n.completedWishesEmptyTitle,
                style: AppTextStyles.small.copyWith(color: AppColors.makara),
              ),
            );
          }

          final filtered = _filterAndSort(completedWishes.toList());

          return Column(
            children: [
              _SearchBar(
                searchController: _searchController,
                searchFocusNode: _searchFocusNode,
                searchQuery: _searchQuery,
                sort: _sort,
                onSortChanged: (newSort) => setState(() => _sort = newSort),
                onClearFocus: _clearFocus,
              ),
              Expanded(
                child: ColoredBox(
                  color: AppColors.gainsboro,
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            l10n.completedWishesEmptyTitle,
                            style: AppTextStyles.small
                                .copyWith(color: AppColors.makara),
                          ),
                        )
                      : AnimatedListView<CompletedWishWithDetails>(
                          // The list scrolls under the system navigation
                          // bar, its last item ends above it
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            32 + MediaQuery.viewPaddingOf(context).bottom,
                          ),
                          items: filtered,
                          animationDuration: const Duration(milliseconds: 500),
                          itemSpacing: 12,
                          itemEquality: (oldItem, newItem) =>
                              oldItem.wish.id == newItem.wish.id,
                          itemBuilder: (context, item, index) {
                            return _CompletedWishCard(
                              item: item,
                              userId: userId,
                              // The screen's context (not the item's): the
                              // dialogs open once the options sheet is
                              // closed, when the card's can be unmounted
                              onOptionsPressed: userId == null
                                  ? () => showCompletedWishOptionsBottomSheet(
                                        this.context,
                                        ref,
                                        item,
                                      )
                                  : null,
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.searchController,
    required this.searchFocusNode,
    required this.searchQuery,
    required this.sort,
    required this.onSortChanged,
    required this.onClearFocus,
  });

  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchQuery;
  final CompletedWishSort sort;
  final Function(CompletedWishSort) onSortChanged;
  final VoidCallback onClearFocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.gainsboro,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(32),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SearchField(
              searchController: searchController,
              searchFocusNode: searchFocusNode,
              searchQuery: searchQuery,
              hintText: context.l10n.wishlistSearchHint,
              onClearFocus: onClearFocus,
            ),
          ),
          const Gap(12),
          SearchBarButton(
            icon: Icons.sort,
            smallIcon: sort.type.icon,
            onTap: () {
              showCompletedWishSortBottomSheet(
                context,
                currentSort: sort,
                onSortChanged: onSortChanged,
              );
            },
          ),
          const Gap(8),
          SearchBarButton(
            icon: sort.icon,
            onTap: () {
              final newSort = sort.toggleOrder();
              onSortChanged(newSort);
            },
          ),
        ],
      ),
    );
  }
}

class _CompletedWishCard extends StatelessWidget {
  const _CompletedWishCard({
    required this.item,
    required this.userId,
    required this.onOptionsPressed,
  });

  final CompletedWishWithDetails item;

  /// See [CompletedWishesScreen.userId]
  final String? userId;

  /// Opens the options of the wish: null for another user's wishes, which are
  /// read-only.
  final VoidCallback? onOptionsPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wish = item.wish;

    return Card(
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      child: InkWell(
        onTap: () => ConsultWishRoute(
          wish.wishlistId,
          wish.id,
          wishIds: [wish.id],
          showActions: false,
          quantityDisplay: WishQuantityDisplay.completed,
          completedByUserId: userId,
        ).push(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CompletedWishImage(
                iconUrl: wish.iconUrl,
                quantity: item.quantity,
                size: 56,
                borderRadius: 12,
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wish.name,
                      style: AppTextStyles.small.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Gap(2),
                    Row(
                      children: [
                        // Every member of a collaborative wishlist received it
                        if (item.isFromCollaborativeWishlist) ...[
                          Icon(
                            Icons.people_alt,
                            size: 14,
                            color: AppColors.makara,
                            semanticLabel: l10n.receivedOnCollaborativeWishlist,
                          ),
                          const Gap(4),
                        ],
                        Expanded(
                          child: Text(
                            item.isFromDeletedWishlist
                                ? l10n.deletedWishlist
                                : item.fromWishlistName,
                            style: AppTextStyles.smaller.copyWith(
                              color: AppColors.makara,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Gap(8),
                        Text(
                          DateFormat.yMMMd(
                            Localizations.localeOf(context).toString(),
                          ).format(item.completedAt.toLocal()),
                          style: AppTextStyles.smaller.copyWith(
                            color: AppColors.makara,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onOptionsPressed case final onOptionsPressed?) ...[
                const Gap(8),
                IconButton(
                  icon: const Icon(Icons.more_vert, color: AppColors.makara),
                  tooltip: l10n.completedWishOptions,
                  onPressed: onOptionsPressed,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
