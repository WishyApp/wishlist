import 'package:animated_reorderable_list/animated_reorderable_list.dart';
// `MotionListImpl` is the sliver behind `AnimatedReorderableGridView`, which is
// not exported. The grid widget wraps it in its own `CustomScrollView`, and the
// drag autoscroll scrolls the nearest `Scrollable`: inside a page that scrolls,
// that inner view would swallow the autoscroll and the page would stay still
// while a wishlist is dragged to the bottom. Using the sliver directly in the
// page's own `CustomScrollView` makes the page the one that scrolls.
// The one default that differs from the grid view is `longPressDraggable`
// (true there, false here): it is set explicitly below.
// Recheck this import on any upgrade of animated_reorderable_list (the
// dependency is pinned to 1.1.1 for that reason).
// ignore: implementation_imports
import 'package:animated_reorderable_list/src/builder/motion_list_impl.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/wishlist_service.dart';
import 'package:wishlist/shared/models/wishlist/wishlist.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/wishlists_grid.dart';

/// Reorderable grid of wishlists, as a sliver for a page's `CustomScrollView`.
/// A drag and drop saves the new order, which shows at once while the stream
/// catches up.
class SliverWishlistsGrid extends ConsumerStatefulWidget {
  const SliverWishlistsGrid({super.key, required this.wishlists});

  final List<Wishlist> wishlists;

  @override
  ConsumerState<SliverWishlistsGrid> createState() =>
      _SliverWishlistsGridState();
}

class _SliverWishlistsGridState extends ConsumerState<SliverWishlistsGrid> {
  List<Wishlist>? _optimisticWishlists;

  /// The order is saved and the stream reloaded: [_optimisticWishlists] holds
  /// the reloaded wishlists until the stream brings them to the widget.
  bool _isReloaded = false;

  List<Wishlist> get _displayedWishlists =>
      _optimisticWishlists ?? widget.wishlists;

  @override
  void didUpdateWidget(SliverWishlistsGrid oldWidget) {
    super.didUpdateWidget(oldWidget);

    // With an optimistic order, check whether the stream data matches it
    if (_optimisticWishlists != null) {
      // Reloaded after the save: what the stream sends now is as recent
      if (_isReloaded ||
          _isOrderMatching(widget.wishlists, _optimisticWishlists!) ||
          !_haveSameIds(widget.wishlists, _optimisticWishlists!)) {
        // The stream caught up with the optimistic order, or a wishlist came
        // or went: the stream knows better (it reloaded, so it has the saved
        // order). A reorder of collaborative wishlists only sends no event,
        // so waiting for the same order would keep a deleted wishlist, or
        // hide a new one.
        _releaseOptimisticOrder();
      }
    }
  }

  void _releaseOptimisticOrder() {
    _optimisticWishlists = null;
    _isReloaded = false;
  }

  bool _haveSameIds(List<Wishlist> list1, List<Wishlist> list2) {
    final ids = {for (final wishlist in list1) wishlist.id};
    return list1.length == list2.length &&
        list2.every((wishlist) => ids.contains(wishlist.id));
  }

  bool _isOrderMatching(List<Wishlist> list1, List<Wishlist> list2) {
    if (list1.length != list2.length) {
      return false;
    }

    // Same order of ids
    for (var i = 0; i < list1.length; i++) {
      if (list1[i].id != list2[i].id) {
        return false;
      }
    }

    return true;
  }

  Future<void> _handleReorder(int oldIndex, int newIndex) async {
    final reorderedWishlists = List<Wishlist>.from(_displayedWishlists);
    final wishlist = reorderedWishlists.removeAt(oldIndex);
    reorderedWishlists.insert(newIndex, wishlist);

    setState(() {
      _optimisticWishlists = reorderedWishlists;
      _isReloaded = false;
    });

    final service = ref.read(wishlistServiceProvider);
    final errorMessage = context.l10n.genericError;
    final IList<Wishlist>? reloaded;
    try {
      reloaded =
          await service.updateWishlistsOrder(reorderedWishlists.toIList());
    } catch (_) {
      if (!mounted) {
        return;
      }
      // The order was not saved: back to the one of the stream, unless a newer
      // reorder has taken over in the meantime
      if (identical(_optimisticWishlists, reorderedWishlists)) {
        setState(_releaseOptimisticOrder);
      }
      showAppSnackBar(context, errorMessage, type: SnackBarType.error);
      return;
    }
    // Without the reloaded wishlists, the optimistic order stays until the
    // stream matches it, or a wishlist comes or goes. A newer reorder handles
    // its own save.
    if (!mounted ||
        reloaded == null ||
        !identical(_optimisticWishlists, reorderedWishlists)) {
      return;
    }
    // The saved order with the wishlists as they are now (another device may
    // have reordered or renamed them meanwhile): shown until the stream brings
    // them, then the stream alone. A reorder of collaborative wishlists only
    // sends no event, and the stream may have reloaded the same wishlists
    // in their former order before the save.
    setState(() {
      if (listEquals(widget.wishlists, reloaded!.unlock)) {
        _releaseOptimisticOrder();
      } else {
        _optimisticWishlists = reloaded.toList();
        _isReloaded = true;
      }
    });
  }

  Widget _buildProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: animation,
        curve: Curves.easeInOut,
      ).drive(Tween(begin: 1, end: 1.2)),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimationLimiter(
      child: MotionListImpl<Wishlist>.grid(
        items: _displayedWishlists,
        onReorder: _handleReorder,
        proxyDecorator: _buildProxyDecorator,
        sliverGridDelegate: wishlistsGridDelegate,
        scrollDirection: Axis.vertical,
        // AnimatedReorderableGridView defaults to true, MotionListImpl to
        // false: without it a card lifts on touch and the page can't scroll.
        longPressDraggable: true,
        isSameItem: (a, b) => a.id == b.id,
        enterTransition: [
          FadeIn(
            curve: Curves.easeInOut,
            duration: wishlistsGridAnimationDuration,
          ),
          ScaleIn(
            curve: Curves.easeInOut,
            duration: wishlistsGridAnimationDuration,
          ),
        ],
        itemBuilder: (context, index) =>
            buildWishlistGridCard(_displayedWishlists[index], index),
      ),
    );
  }
}
