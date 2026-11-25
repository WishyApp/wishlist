import 'dart:async';

import 'package:flutter/material.dart';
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
/// playing) and outside of the home tabs, and the items that appear later are
/// shown as they are.
///
/// Same stagger as `AnimationConfiguration.staggeredList`: [position] times
/// [delay] (a sixth of [duration] by default).
class EntranceReplay extends StatefulWidget {
  const EntranceReplay({
    super.key,
    required this.position,
    required this.child,
    this.duration = const Duration(milliseconds: 375),
    this.delay,
    this.verticalOffset = 0,
    this.initialScale = 1,
  });

  final int position;
  final Widget child;
  final Duration duration;

  /// Time between two positions.
  final Duration? delay;

  /// The distance the item slides over, from below.
  final double verticalOffset;

  /// The scale the item grows from.
  final double initialScale;

  @override
  State<EntranceReplay> createState() => _EntranceReplayState();
}

class _EntranceReplayState extends State<EntranceReplay>
    with SingleTickerProviderStateMixin {
  // Settled (1) unless a replay is running
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late final Animation<double> _curved =
      CurvedAnimation(parent: _controller, curve: Curves.ease);
  Timer? _timer;

  Listenable? _entrance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A page that is built while coming in is signalled before its items
    // exist: its staggered animation is the one playing
    final entrance = HomeTabVisibility.entranceOf(context);
    if (entrance != _entrance) {
      _entrance?.removeListener(_replay);
      _entrance = entrance?..addListener(_replay);
    }
  }

  void _replay() {
    final step = widget.delay ??
        Duration(milliseconds: widget.duration.inMilliseconds ~/ 6);
    _timer?.cancel();
    _controller.value = 0;
    _timer = Timer(step * widget.position, _controller.forward);
  }

  @override
  void dispose() {
    _entrance?.removeListener(_replay);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      child: widget.child,
      builder: (context, child) {
        final t = _curved.value;
        var result = FadeTransition(opacity: _curved, child: child);
        if (widget.verticalOffset != 0) {
          result = FadeTransition(
            opacity: _curved,
            child: Transform.translate(
              offset: Offset(0, widget.verticalOffset * (1 - t)),
              child: child,
            ),
          );
        } else if (widget.initialScale != 1) {
          result = FadeTransition(
            opacity: _curved,
            child: Transform.scale(
              scale: widget.initialScale + (1 - widget.initialScale) * t,
              child: child,
            ),
          );
        }
        return result;
      },
    );
  }
}
