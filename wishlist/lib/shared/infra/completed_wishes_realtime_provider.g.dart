// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'completed_wishes_realtime_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// StreamProvider qui écoute en temps réel tous les wishs complétés
/// par l'utilisateur courant.
///
/// Se met à jour automatiquement quand :
/// - L'utilisateur complète/dé-complète un wish (user_completed_wishs)
/// - Un wish complété est modifié/supprimé (wishs)
/// - La wishlist d'origine est renommée (wishlists)
/// - Le pseudo/avatar du propriétaire change (profiles)

@ProviderFor(completedWishesRealtime)
final completedWishesRealtimeProvider = CompletedWishesRealtimeProvider._();

/// StreamProvider qui écoute en temps réel tous les wishs complétés
/// par l'utilisateur courant.
///
/// Se met à jour automatiquement quand :
/// - L'utilisateur complète/dé-complète un wish (user_completed_wishs)
/// - Un wish complété est modifié/supprimé (wishs)
/// - La wishlist d'origine est renommée (wishlists)
/// - Le pseudo/avatar du propriétaire change (profiles)

final class CompletedWishesRealtimeProvider extends $FunctionalProvider<
        AsyncValue<IList<CompletedWishWithDetails>>,
        IList<CompletedWishWithDetails>,
        Stream<IList<CompletedWishWithDetails>>>
    with
        $FutureModifier<IList<CompletedWishWithDetails>>,
        $StreamProvider<IList<CompletedWishWithDetails>> {
  /// StreamProvider qui écoute en temps réel tous les wishs complétés
  /// par l'utilisateur courant.
  ///
  /// Se met à jour automatiquement quand :
  /// - L'utilisateur complète/dé-complète un wish (user_completed_wishs)
  /// - Un wish complété est modifié/supprimé (wishs)
  /// - La wishlist d'origine est renommée (wishlists)
  /// - Le pseudo/avatar du propriétaire change (profiles)
  CompletedWishesRealtimeProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'completedWishesRealtimeProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$completedWishesRealtimeHash();

  @$internal
  @override
  $StreamProviderElement<IList<CompletedWishWithDetails>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<IList<CompletedWishWithDetails>> create(Ref ref) {
    return completedWishesRealtime(ref);
  }
}

String _$completedWishesRealtimeHash() =>
    r'41810606af1194b17ca0c28cb51980a8ca9f64f6';

/// StreamProvider paramétré pour les wishs complétés d'un autre utilisateur.

@ProviderFor(completedWishesByUserRealtime)
final completedWishesByUserRealtimeProvider =
    CompletedWishesByUserRealtimeFamily._();

/// StreamProvider paramétré pour les wishs complétés d'un autre utilisateur.

final class CompletedWishesByUserRealtimeProvider extends $FunctionalProvider<
        AsyncValue<IList<CompletedWishWithDetails>>,
        IList<CompletedWishWithDetails>,
        Stream<IList<CompletedWishWithDetails>>>
    with
        $FutureModifier<IList<CompletedWishWithDetails>>,
        $StreamProvider<IList<CompletedWishWithDetails>> {
  /// StreamProvider paramétré pour les wishs complétés d'un autre utilisateur.
  CompletedWishesByUserRealtimeProvider._(
      {required CompletedWishesByUserRealtimeFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'completedWishesByUserRealtimeProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$completedWishesByUserRealtimeHash();

  @override
  String toString() {
    return r'completedWishesByUserRealtimeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<IList<CompletedWishWithDetails>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<IList<CompletedWishWithDetails>> create(Ref ref) {
    final argument = this.argument as String;
    return completedWishesByUserRealtime(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CompletedWishesByUserRealtimeProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$completedWishesByUserRealtimeHash() =>
    r'2fbeeb6972e5071b78e254ff6a9ad6855bfe98f1';

/// StreamProvider paramétré pour les wishs complétés d'un autre utilisateur.

final class CompletedWishesByUserRealtimeFamily extends $Family
    with
        $FunctionalFamilyOverride<Stream<IList<CompletedWishWithDetails>>,
            String> {
  CompletedWishesByUserRealtimeFamily._()
      : super(
          retry: null,
          name: r'completedWishesByUserRealtimeProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// StreamProvider paramétré pour les wishs complétés d'un autre utilisateur.

  CompletedWishesByUserRealtimeProvider call(
    String userId,
  ) =>
      CompletedWishesByUserRealtimeProvider._(argument: userId, from: this);

  @override
  String toString() => r'completedWishesByUserRealtimeProvider';
}
