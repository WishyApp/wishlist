import 'package:wishlist/shared/models/booked_wish_sort_type.dart';
import 'package:wishlist/shared/models/booked_wish_with_details/booked_wish_with_details.dart';
import 'package:wishlist/shared/utils/string_utils.dart';

/// Utilitaires pour le tri et le filtrage des booked wishes
class BookedWishSortUtils {
  BookedWishSortUtils._();

  /// Filtre et groupe les booked wishes par utilisateur.
  ///
  /// [ownerName] gives the name shown for the owner (their name for friends
  /// or their pseudo), the pseudo by default: the groups are sorted by it,
  /// and the search matches it as well as the pseudo.
  static Map<String, List<BookedWishWithDetails>> filterAndGroupWishes(
    List<BookedWishWithDetails> bookedWishes, {
    required BookedWishSort sort,
    String searchQuery = '',
    String Function(BookedWishWithDetails bookedWish)? ownerName,
  }) {
    String nameOf(BookedWishWithDetails bookedWish) =>
        ownerName?.call(bookedWish) ?? bookedWish.ownerPseudo;

    // Normaliser la query de recherche
    final normalizedQuery =
        searchQuery.isEmpty ? '' : normalizeString(searchQuery);

    // Filtrer par recherche
    final filtered = bookedWishes.where((bookedWish) {
      if (normalizedQuery.isEmpty) {
        return true;
      }

      final wishName = normalizeString(bookedWish.wish.name);
      final ownerPseudo = normalizeString(bookedWish.ownerPseudo);
      final ownerShownName = normalizeString(nameOf(bookedWish));

      return wishName.contains(normalizedQuery) ||
          ownerPseudo.contains(normalizedQuery) ||
          ownerShownName.contains(normalizedQuery);
    }).toList();

    // Grouper par utilisateur
    final grouped = <String, List<BookedWishWithDetails>>{};
    for (final bookedWish in filtered) {
      grouped.putIfAbsent(bookedWish.ownerId, () => []).add(bookedWish);
    }

    // Trier les wishs dans chaque groupe par favoris puis alphabétique
    for (final entry in grouped.entries) {
      entry.value.sort((a, b) {
        // D'abord par favori (favoris en premier)
        if (a.wish.isFavourite != b.wish.isFavourite) {
          return a.wish.isFavourite ? -1 : 1;
        }
        // Ensuite par ordre alphabétique
        final nameA = normalizeString(a.wish.name);
        final nameB = normalizeString(b.wish.name);
        return nameA.compareTo(nameB);
      });
    }

    // Trier les groupes
    final sortedEntries = grouped.entries.toList();

    switch (sort.type) {
      case BookedWishSortType.alphabetical:
        sortedEntries.sort((a, b) {
          final name1 = normalizeString(nameOf(a.value.first));
          final name2 = normalizeString(nameOf(b.value.first));
          return sort.order == SortOrder.ascending
              ? name1.compareTo(name2)
              : name2.compareTo(name1);
        });
      case BookedWishSortType.bookingCount:
        sortedEntries.sort((a, b) {
          final count1 = a.value.length;
          final count2 = b.value.length;
          return sort.order == SortOrder.ascending
              ? count1.compareTo(count2)
              : count2.compareTo(count1);
        });
    }

    return Map.fromEntries(sortedEntries);
  }
}
