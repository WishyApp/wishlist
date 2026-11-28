import 'package:flutter/widgets.dart';

/// Tells a page of the home tabs whether its tab is the one in front. The
/// tabs are kept alive, so a hidden one is still mounted and its route is still
/// the current one: what must only happen while the user sees the tab asks
/// here. Unlike a `TickerMode`, it does not freeze the animations of the page
/// coming in during a swipe.
class HomeTabVisibility extends InheritedWidget {
  const HomeTabVisibility({
    super.key,
    required this.isVisible,
    this.entrance,
    required super.child,
  });

  final bool isVisible;

  /// Notifies when the page starts coming into the viewport (see
  /// `PageEntranceTracker`), to play its entrance again. Not part of what makes
  /// the dependents rebuild: they listen to it.
  final Listenable? entrance;

  /// Whether the tab is in front, or null outside of the home tabs.
  static bool? isVisibleOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<HomeTabVisibility>()
      ?.isVisible;

  /// The entrance signal of the tab, without depending on the tab.
  static Listenable? entranceOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HomeTabVisibility>()?.entrance;

  @override
  bool updateShouldNotify(HomeTabVisibility oldWidget) =>
      isVisible != oldWidget.isVisible;
}
