import 'package:flutter/widgets.dart';

/// Tells each page of a [PageController] when it starts coming into the
/// viewport after having been fully off-screen (a swipe, an animated or a
/// direct jump to it). A page is armed once it is fully off-screen again, so
/// hovering near the edge does not signal repeatedly. Nothing is notified, and
/// nothing rebuilt, on the other scroll ticks.
class PageEntranceTracker {
  PageEntranceTracker({
    required this.controller,
    required int pageCount,
    required int initialPage,
  })  : _armed = [for (var i = 0; i < pageCount; i++) i != initialPage],
        _entrances = [for (var i = 0; i < pageCount; i++) _Signal()] {
    controller.addListener(_onScroll);
  }

  final PageController controller;
  final List<bool> _armed;
  final List<_Signal> _entrances;

  /// Notifies each time the page at [index] starts coming in.
  Listenable entrance(int index) => _entrances[index];

  void _onScroll() {
    if (!controller.hasClients) {
      return;
    }
    final page = controller.page;
    if (page == null) {
      return;
    }
    final width = controller.position.viewportDimension;
    if (width <= 0) {
      return;
    }
    // Less than a pixel of a page in the viewport is none: a snap animation
    // stops within its tolerance, not exactly on the page.
    final offScreen = 1 - 1 / width;
    for (var i = 0; i < _armed.length; i++) {
      if ((page - i).abs() >= offScreen) {
        _armed[i] = true;
      } else if (_armed[i]) {
        _armed[i] = false;
        _entrances[i].signal();
      }
    }
  }

  void dispose() {
    controller.removeListener(_onScroll);
    for (final entrance in _entrances) {
      entrance.dispose();
    }
  }
}

class _Signal extends ChangeNotifier {
  void signal() => notifyListeners();
}
