import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlist/shared/currency/currencies.dart';

/// The currencies the user picked last, most recent first, kept on this
/// device. Empty until the saved ones are read.
final recentCurrenciesProvider =
    NotifierProvider<RecentCurrenciesNotifier, List<String>>(
  RecentCurrenciesNotifier.new,
);

class RecentCurrenciesNotifier extends Notifier<List<String>> {
  static const _key = 'recent_currencies';
  static const maxCount = 3;

  @override
  List<String> build() {
    unawaited(_load());
    return const [];
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = (prefs.getStringList(_key) ?? const <String>[])
          .where(isSupportedCurrency);
      // A pick made before the read ended stays first.
      state = _merge(state, saved);
    } on Object catch (e) {
      debugPrint('[Wishy currencies] could not read the recent ones: $e');
    }
  }

  /// Puts [code] first (once), keeps [maxCount] codes, and saves them.
  void add(String code) {
    state = _merge([code], state);
    unawaited(_save(state));
  }

  static List<String> _merge(Iterable<String> first, Iterable<String> then) =>
      {...first, ...then}.take(maxCount).toList(growable: false);

  /// Merged with what is on disk: a pick made before the first read ended
  /// must not erase the older recent currencies.
  Future<void> _save(List<String> codes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final onDisk = (prefs.getStringList(_key) ?? const <String>[])
          .where(isSupportedCurrency);
      await prefs.setStringList(_key, _merge(codes, onDisk));
    } on Object catch (e) {
      debugPrint('[Wishy currencies] could not save the recent ones: $e');
    }
  }
}
