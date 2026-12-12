import 'package:flutter_riverpod/misc.dart' show Override;

/// Keeps the last override of each provider.
///
/// Riverpod 2 let a test override a provider already overridden by a shared
/// helper (the last one won); Riverpod 3 refuses a provider overridden twice
/// in the same container, so lists that combine helpers go through here.
List<Override> lastOverrideWins(Iterable<Override> overrides) {
  final byProvider = <Object, Override>{};
  for (final override in overrides) {
    // `origin` is the provider (or family) the override replaces.
    // ignore: invalid_use_of_visible_for_testing_member
    byProvider[override.origin] = override;
  }
  return byProvider.values.toList();
}
