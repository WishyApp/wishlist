import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/booked_wishes/view/booked_wishes_screen.dart';
import 'package:wishlist/modules/friends/view/screens/friends_screen.dart';
import 'package:wishlist/modules/friends/view/widgets/add_friend_bottom_sheet.dart';
import 'package:wishlist/modules/home/view/home_screen.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';
import 'package:wishlist/shared/navigation/page_entrance_tracker.dart';
import 'package:wishlist/shared/theme/widgets/app_scaffold.dart';
import 'package:wishlist/shared/widgets/dialogs/create_dialog.dart';
import 'package:wishlist/shared/widgets/floating_nav_bar.dart';
import 'package:wishlist/shared/widgets/nav_bar_add_button.dart';

enum FloatingNavBarTab { home, friends, bookedWishes }

class FloatingNavBarNavigator extends ConsumerStatefulWidget {
  const FloatingNavBarNavigator({
    super.key,
    this.currentTab = FloatingNavBarTab.home,
  });

  final FloatingNavBarTab currentTab;

  @override
  ConsumerState<FloatingNavBarNavigator> createState() =>
      _FloatingNavBarNavigatorState();
}

class _FloatingNavBarNavigatorState
    extends ConsumerState<FloatingNavBarNavigator>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late TabController _tabController;
  late IconData _floatingActionButtonIcon;
  late VoidCallback _onFloatingActionButtonPressed;

  late List<_FloatingActionButtonBehaviour> floatingActionButtonBehaviours = [
    _FloatingActionButtonBehaviour(
      icon: Icons.add,
      onPressed: () => showCreateDialog(context, ref),
    ),
    _FloatingActionButtonBehaviour(
      icon: Icons.person_add_alt_1,
      onPressed: () => showAddFriendBottomSheet(context),
    ),
    _FloatingActionButtonBehaviour(
      icon: Icons.add,
      onPressed: () => showCreateDialog(context, ref),
    ),
  ];

  @override
  void initState() {
    super.initState();
    final index = FloatingNavBarTab.values.indexOf(widget.currentTab);
    _pageController = PageController(
      initialPage: index,
    );
    _tabController = TabController(
      length: FloatingNavBarTab.values.length,
      vsync: this,
      initialIndex: index,
    );
    updateFloatingActionButton(index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void updateFloatingActionButton(int index) {
    setState(() {
      _floatingActionButtonIcon = floatingActionButtonBehaviours[index].icon;
      _onFloatingActionButtonPressed =
          floatingActionButtonBehaviours[index].onPressed;
    });
  }

  void _onPageChanged(int index) {
    _tabController.animateTo(index);
    updateFloatingActionButton(index);
  }

  void _onTabChanged(FloatingNavBarTab tab) {
    final pageIndex = FloatingNavBarTab.values.indexOf(tab);
    final pageControllerPage = _pageController.page;
    // pageControllerPage should never be null
    if (pageControllerPage == null) {
      return;
    }

    // check if if we are already animating to go to the same page
    if (pageControllerPage.round() == pageIndex) {
      return;
    }

    if ((pageControllerPage - pageIndex).abs() >= 2) {
      // si différence de + de 2 pages, on ne fait pas l'animation
      _pageController.jumpToPage(pageIndex);
    } else {
      _pageController.animateToPage(
        pageIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
    updateFloatingActionButton(pageIndex);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      floatingActionButton: NavBarAddButton(
        icon: _floatingActionButtonIcon,
        onPressed: _onFloatingActionButtonPressed,
      ),
      bottomNavigationBar: FloatingNavBar(
        onTabChanged: _onTabChanged,
        currentTab: FloatingNavBarTab.values[_tabController.index],
        tabController: _tabController,
      ),
      body: HomeTabsView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: const [
          HomeScreen(),
          FriendsScreen(),
          BookedWishesScreen(),
        ],
      ),
    );
  }
}

/// The pages of the home tabs. Each one is kept alive once shown
/// ([KeepAlivePage]) and told by [HomeTabVisibility] whether it is the one in
/// front, and when it starts coming back into the viewport.
///
/// A page is in front once the pages have come to rest on it, not as soon as
/// a swipe passes the middle (`onPageChanged`, the nav bar): a swipe given up
/// past the middle does not hide the page it started from. The page left
/// loses the keyboard focus it had: it is still built, and its text field
/// would keep the keyboard open over the next one.
class HomeTabsView extends StatefulWidget {
  const HomeTabsView({
    super.key,
    required this.controller,
    required this.children,
    this.onPageChanged,
  });

  final PageController controller;
  final ValueChanged<int>? onPageChanged;
  final List<Widget> children;

  @override
  State<HomeTabsView> createState() => _HomeTabsViewState();
}

class _HomeTabsViewState extends State<HomeTabsView> {
  late final PageEntranceTracker _entrances = PageEntranceTracker(
    controller: widget.controller,
    pageCount: widget.children.length,
    initialPage: widget.controller.initialPage,
  );

  /// One per page, to know whether the focus is inside it.
  late final List<FocusNode> _pageFocus = [
    for (var i = 0; i < widget.children.length; i++)
      FocusNode(
        debugLabel: 'Home tab $i',
        canRequestFocus: false,
        skipTraversal: true,
      ),
  ];

  late int _shown = widget.controller.initialPage;

  @override
  void dispose() {
    _entrances.dispose();
    for (final node in _pageFocus) {
      node.dispose();
    }
    super.dispose();
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    // The pages themselves, not a list inside one of them
    if (notification.depth != 0) {
      return false;
    }
    final page = widget.controller.page;
    final width = notification.metrics.viewportDimension;
    if (page == null || width <= 0) {
      return false;
    }
    final settled = page.round();
    // At rest on a page (within a pixel: a snap animation stops within its
    // tolerance), not held by the user between two of them
    if ((page - settled).abs() * width < 1 && settled != _shown) {
      if (_pageFocus[_shown].hasFocus) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
      setState(() => _shown = settled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollEndNotification>(
      onNotification: _onScrollEnd,
      child: PageView(
        controller: widget.controller,
        onPageChanged: widget.onPageChanged,
        children: [
          for (final (index, page) in widget.children.indexed)
            HomeTabVisibility(
              isVisible: index == _shown,
              entrance: _entrances.entrance(index),
              child: Focus(
                focusNode: _pageFocus[index],
                child: KeepAlivePage(child: page),
              ),
            ),
        ],
      ),
    );
  }
}

/// Keeps a page of the tabs [PageView] built once it was shown: swiping away
/// does not dispose its state, its live providers and its entrance animation.
class KeepAlivePage extends StatefulWidget {
  const KeepAlivePage({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _FloatingActionButtonBehaviour {
  _FloatingActionButtonBehaviour({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;
}
