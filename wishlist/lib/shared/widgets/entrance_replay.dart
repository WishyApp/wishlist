import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/shared/navigation/home_tab_visibility.dart';

/// Plays again the entrance of an item (fade, and slide or scale) when the
/// home tab it is in starts coming back into the viewport after having been
/// left (`HomeTabVisibility.entrance`).
///
/// The home tabs are kept alive, so nothing is rebuilt when coming back and the
/// staggered animations of the first build (`AnimationLimiter`) do not run
/// again. This one only animates what is drawn: the child keeps its place in
/// the tree, hence its state, its keys and the scroll position of the list
/// around it. It does nothing at the first build (the staggered animation is
/// playing), with reduced motion, and outside of the home tabs (the child is
/// returned as is). The items that appear later are shown as they are, and so
/// are the ones off the screen when it plays.
///
/// Same stagger as `AnimationConfiguration.staggeredList` (a sixth of
/// [duration] per position), counted from the first item on the screen: a list
/// scrolled down does not wait for the items above.
class EntranceReplay extends StatefulWidget {
  const EntranceReplay({
    super.key,
    required this.position,
    required this.child,
    this.duration = const Duration(milliseconds: 375),
    this.verticalOffset = 0,
    this.initialScale = 1,
    this.obscuredTop = 0,
  });

  final int position;
  final Widget child;
  final Duration duration;

  /// The distance the item slides over, from below.
  final double verticalOffset;

  /// The scale the item grows from.
  final double initialScale;

  /// The height at the top of the viewport hidden by a header laid over the
  /// list: the items under it are not on the screen.
  final double obscuredTop;

  @override
  State<EntranceReplay> createState() => _EntranceReplayState();
}

/// The items of each tab, found from its entrance signal: each one needs to
/// know which is the first on the screen.
final _items = Expando<Set<_EntranceReplayState>>('EntranceReplay');

class _EntranceReplayState extends State<EntranceReplay>
    with SingleTickerProviderStateMixin {
  // Settled (1) unless a replay is running. Only with a signal to listen to.
  AnimationController? _controller;
  CurvedAnimation? _curved;
  Timer? _timer;

  Listenable? _entrance;
  // Decided once: the shape of the tree must not change for a given item
  bool? _enabled;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // A page that is built while coming in is signalled before its items
    // exist: its staggered animation is the one playing
    final entrance = HomeTabVisibility.entranceOf(context);
    _enabled ??= entrance != null;
    if (entrance != _entrance) {
      _stopListening();
      _entrance = entrance;
      if (entrance != null) {
        entrance.addListener(_replay);
        (_items[entrance] ??= {}).add(this);
      }
    }
    if (_enabled! && _controller == null) {
      final controller = AnimationController(
        vsync: this,
        duration: widget.duration,
        value: 1,
      );
      _controller = controller;
      _curved = CurvedAnimation(parent: controller, curve: Curves.ease);
    }
  }

  void _stopListening() {
    final entrance = _entrance;
    if (entrance != null) {
      entrance.removeListener(_replay);
      _items[entrance]?.remove(this);
    }
  }

  /// Whether any of the item is on the screen of the viewport that scrolls it,
  /// below [EntranceReplay.obscuredTop] (false when it is not laid out).
  bool get _isOnScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return false;
    }
    // A render box in practice (the viewports of a scroll view)
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox || !viewport.hasSize) {
      return false;
    }
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top < viewport.size.height &&
        top + box.size.height > widget.obscuredTop;
  }

  void _replay() {
    final controller = _controller;
    final entrance = _entrance;
    if (!mounted ||
        controller == null ||
        entrance == null ||
        _reduceMotion ||
        !_isOnScreen) {
      return;
    }
    final firstOnScreen = [
      for (final item in _items[entrance] ?? <_EntranceReplayState>{})
        if (item.mounted && item._isOnScreen) item.widget.position,
    ].fold(widget.position, (a, b) => a < b ? a : b);
    final step = Duration(milliseconds: widget.duration.inMilliseconds ~/ 6);
    _timer?.cancel();
    controller.value = 0;
    _timer =
        Timer(step * (widget.position - firstOnScreen), controller.forward);
  }

  @override
  void dispose() {
    _stopListening();
    _timer?.cancel();
    _curved?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = _curved;
    if (curved == null) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) {
        final t = curved.value;
        final Widget moved;
        if (widget.verticalOffset != 0) {
          moved = Transform.translate(
            offset: Offset(0, widget.verticalOffset * (1 - t)),
            child: child,
          );
        } else if (widget.initialScale != 1) {
          moved = Transform.scale(
            scale: widget.initialScale + (1 - widget.initialScale) * t,
            child: child,
          );
        } else {
          moved = child!;
        }
        return FadeTransition(opacity: curved, child: moved);
      },
    );
  }
}
