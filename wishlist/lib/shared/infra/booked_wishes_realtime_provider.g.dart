// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booked_wishes_realtime_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// StreamProvider qui écoute en temps réel tous les wishs réservés
/// par l'utilisateur courant.
///
/// Se met à jour automatiquement quand :
/// - L'utilisateur réserve/annule une réservation (wish_taken_by_user)
/// - Un wish réservé est modifié/supprimé (wishs)
/// - Le nom d'une wishlist change (wishlists)
/// - Le pseudo/avatar du propriétaire change (profiles)

@ProviderFor(bookedWishesRealtime)
final bookedWishesRealtimeProvider = BookedWishesRealtimeProvider._();

/// StreamProvider qui écoute en temps réel tous les wishs réservés
/// par l'utilisateur courant.
///
/// Se met à jour automatiquement quand :
/// - L'utilisateur réserve/annule une réservation (wish_taken_by_user)
/// - Un wish réservé est modifié/supprimé (wishs)
/// - Le nom d'une wishlist change (wishlists)
/// - Le pseudo/avatar du propriétaire change (profiles)

final class BookedWishesRealtimeProvider extends $FunctionalProvider<
        AsyncValue<IList<BookedWishWithDetails>>,
        IList<BookedWishWithDetails>,
        Stream<IList<BookedWishWithDetails>>>
    with
        $FutureModifier<IList<BookedWishWithDetails>>,
        $StreamProvider<IList<BookedWishWithDetails>> {
  /// StreamProvider qui écoute en temps réel tous les wishs réservés
  /// par l'utilisateur courant.
  ///
  /// Se met à jour automatiquement quand :
  /// - L'utilisateur réserve/annule une réservation (wish_taken_by_user)
  /// - Un wish réservé est modifié/supprimé (wishs)
  /// - Le nom d'une wishlist change (wishlists)
  /// - Le pseudo/avatar du propriétaire change (profiles)
  BookedWishesRealtimeProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'bookedWishesRealtimeProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$bookedWishesRealtimeHash();

  @$internal
  @override
  $StreamProviderElement<IList<BookedWishWithDetails>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<IList<BookedWishWithDetails>> create(Ref ref) {
    return bookedWishesRealtime(ref);
  }
}

String _$bookedWishesRealtimeHash() =>
    r'7ce4fcf22d5e0e4c59a3e96e636657ae22e755a3';
