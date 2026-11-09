import 'dart:async';

import 'package:flutter/material.dart';

class Debouncer {
  Debouncer({required this.milliseconds});
  final int milliseconds;
  Timer? _timer;

  void run(VoidCallback action) {
    final timer = _timer;
    if (timer != null) {
      timer.cancel();
    }

    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  /// Drops the pending action, if any. Call it when the owner goes away.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
