import 'dart:math';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wishlist/shared/infra/utils/update_entity.dart';
import 'package:wishlist/shared/models/wish_taken_by_user/wish_taken_by_user.dart';
import 'package:wishlist/shared/utils/optional.dart';

part 'wish.freezed.dart';
part 'wish.g.dart';

@Freezed(copyWith: false)
abstract class Wish with _$Wish implements Updatable {
  const factory Wish({
    @JsonKey(name: 'id') required int id,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'name') required String name,
    @JsonKey(name: 'description') required String description,
    @JsonKey(name: 'price') double? price,
    @JsonKey(name: 'currency') @Default('EUR') String currency,
    @JsonKey(name: 'link_url') String? linkUrl,
    @JsonKey(name: 'icon_url') String? iconUrl,
    @JsonKey(name: 'is_favourite') @Default(false) bool isFavourite,
    @JsonKey(name: 'quantity') required int quantity,
    @JsonKey(name: 'wishlist_id') required int wishlistId,
    @JsonKey(name: 'updated_by') required String updatedBy,
    @JsonKey(name: 'updated_at') required DateTime updatedAt,

    /// Who added the wish (set by the server, never sent). Null once that
    /// account is deleted, or from a database that does not have the column.
    @JsonKey(name: 'created_by', includeToJson: false) String? createdBy,
    @JsonKey(name: 'taken_by_user', includeToJson: false)
    @Default(IListConst([]))
    IList<WishTakenByUser> takenByUser,
  }) = _Wish;

  const Wish._();

  factory Wish.fromJson(Map<String, dynamic> json) => _$WishFromJson(json);

  /// Quantité totale réservée par tous les utilisateurs
  int get totalBookedQuantity => takenByUser.fold(
        0,
        (sum, reservation) => sum + reservation.quantity,
      );

  /// Quantité disponible restante
  int get availableQuantity => quantity - totalBookedQuantity;

  /// Quantité encore en attente : quantité - max(réservé, reçu). La quantité
  /// reçue par le propriétaire ([receivedQuantity]) consomme d'abord les
  /// réservations (l'ami réserve, offre, puis le propriétaire marque reçu).
  /// Même règle que le serveur : max(réservé, reçu) <= quantité du wish.
  /// Avec [ignoreBookings], les réservations ne comptent pas : quantité -
  /// reçu. C'est le cas d'un propriétaire qui ne voit pas les réservations de
  /// sa wishlist, pour qui elles ne doivent pas se déduire de l'attente.
  int pendingQuantity({
    int receivedQuantity = 0,
    bool ignoreBookings = false,
  }) =>
      (quantity -
              max(ignoreBookings ? 0 : totalBookedQuantity, receivedQuantity))
          .clamp(0, quantity)
          .toInt();

  /// Quantité encore réservée : réservé - reçu. La quantité reçue par le
  /// propriétaire ([receivedQuantity]) consomme d'abord les réservations,
  /// comme pour [pendingQuantity].
  /// Limite : sur une wishlist privée, un ami ne lit que sa propre
  /// réservation alors que la quantité reçue est totale, donc le cadeau reçu
  /// d'un autre ami peut faire disparaître la sienne. Accepté : réserver
  /// exige une wishlist publique, le cas ne se produit que si elle est
  /// devenue privée, ou si le wish a été déplacé vers une wishlist privée,
  /// après plusieurs réservations.
  int remainingBookedQuantity({int receivedQuantity = 0}) =>
      (totalBookedQuantity - receivedQuantity).clamp(0, totalBookedQuantity);

  /// Quantité qu'un ami peut encore réserver (= quantité en attente).
  int bookableQuantity({int receivedQuantity = 0}) =>
      pendingQuantity(receivedQuantity: receivedQuantity);

  /// Vérifie si le wish est entièrement réservé
  bool get isFullyBooked => availableQuantity <= 0;

  @override
  Wish copyWith({
    String? name,
    String? description,
    Optional<double?>? price,
    String? currency,
    String? linkUrl,
    String? iconUrl,
    bool? isFavourite,
    int? quantity,
    int? wishlistId,
    String? updatedBy,
    DateTime? updatedAt,
    IList<WishTakenByUser>? takenByUser,
  }) {
    return Wish(
      id: id,
      createdAt: createdAt,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price.orKeep(this.price),
      currency: currency ?? this.currency,
      linkUrl: linkUrl ?? this.linkUrl,
      iconUrl: iconUrl ?? this.iconUrl,
      isFavourite: isFavourite ?? this.isFavourite,
      quantity: quantity ?? this.quantity,
      wishlistId: wishlistId ?? this.wishlistId,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy,
      takenByUser: takenByUser ?? this.takenByUser,
    );
  }
}
