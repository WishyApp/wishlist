import 'dart:math';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wishlist/shared/infra/utils/update_entity.dart';
import 'package:wishlist/shared/models/group_gift_progress/group_gift_progress.dart';
import 'package:wishlist/shared/models/wish/wish_funding_mode.dart';
import 'package:wishlist/shared/models/wish_contribution/wish_contribution.dart';
import 'package:wishlist/shared/models/wish_taken_by_user/wish_taken_by_user.dart';
import 'package:wishlist/shared/utils/optional.dart';

export 'package:wishlist/shared/models/wish/wish_funding_mode.dart';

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

    /// Booking, or group gift: friends pledge an amount instead of booking.
    /// An unknown value (newer database) reads as booking: the server refuses
    /// a booking that does not fit anyway.
    @JsonKey(
      name: 'funding_mode',
      unknownEnumValue: WishFundingMode.booking,
    )
    @Default(WishFundingMode.booking)
    WishFundingMode fundingMode,

    /// Link to a pot hosted elsewhere (Wishy collects no money). Only on a
    /// group gift.
    @JsonKey(name: 'pot_url') String? potUrl,

    /// Who pledged towards this group gift, without the amounts. Empty for
    /// whoever may not see them (the owner who hides the bookings).
    @JsonKey(name: 'contributions', includeToJson: false)
    @Default(IListConst([]))
    IList<WishContribution> contributions,

    /// Totals of the group gift, from `get_group_gift_progress` (set by the
    /// repository, not read from the wish row).
    @JsonKey(includeFromJson: false, includeToJson: false)
    GroupGiftProgress? groupGiftProgress,
  }) = _Wish;

  const Wish._();

  factory Wish.fromJson(Map<String, dynamic> json) => _$WishFromJson(json);

  /// Quantité totale réservée par tous les utilisateurs
  int get totalBookedQuantity => takenByUser.fold(
        0,
        (sum, reservation) => sum + reservation.quantity,
      );

  /// Quantité disponible restante. Nulle pour un cadeau commun, qui ne se
  /// réserve pas.
  int get availableQuantity => isGroupGift ? 0 : quantity - totalBookedQuantity;

  /// Quantité encore en attente : quantité - max(réservé, reçu). La quantité
  /// reçue par le propriétaire ([receivedQuantity]) consomme d'abord les
  /// réservations (l'ami réserve, offre, puis le propriétaire marque reçu).
  /// Même règle que le serveur : max(réservé, reçu) <= quantité du wish.
  /// Avec [ignoreBookings], les réservations ne comptent pas : quantité -
  /// reçu. C'est le cas d'un propriétaire qui ne voit pas les réservations de
  /// sa wishlist, pour qui elles ne doivent pas se déduire de l'attente.
  /// Un cadeau commun n'a pas de réservation : il est en attente tant que sa
  /// progression visible n'atteint pas le prix.
  int pendingQuantity({
    int receivedQuantity = 0,
    bool ignoreBookings = false,
  }) {
    final booked = isGroupGift
        ? (isGroupGiftComplete && !ignoreBookings ? quantity : 0)
        : (ignoreBookings ? 0 : totalBookedQuantity);
    return (quantity - max(booked, receivedQuantity))
        .clamp(0, quantity)
        .toInt();
  }

  /// Quantité encore réservée : réservé - reçu. La quantité reçue par le
  /// propriétaire ([receivedQuantity]) consomme d'abord les réservations,
  /// comme pour [pendingQuantity].
  /// Limite : sur une wishlist privée, un ami ne lit que sa propre
  /// réservation alors que la quantité reçue est totale, donc le cadeau reçu
  /// d'un autre ami peut faire disparaître la sienne. Accepté : réserver
  /// exige une wishlist publique, le cas ne se produit que si elle est
  /// devenue privée, ou si le wish a été déplacé vers une wishlist privée,
  /// après plusieurs réservations.
  /// Un cadeau commun complet compte comme réservé.
  int remainingBookedQuantity({int receivedQuantity = 0}) {
    final booked = isGroupGift
        ? (isGroupGiftComplete ? quantity : 0)
        : totalBookedQuantity;
    return (booked - receivedQuantity).clamp(0, booked);
  }

  /// Quantité qu'un ami peut encore réserver (= quantité en attente). Nulle
  /// pour un cadeau commun : on y participe, on ne le réserve pas.
  int bookableQuantity({int receivedQuantity = 0}) =>
      isGroupGift ? 0 : pendingQuantity(receivedQuantity: receivedQuantity);

  /// Vérifie si le wish est entièrement réservé
  bool get isFullyBooked => availableQuantity <= 0;

  /// Les amis participent d'un montant au lieu de réserver.
  bool get isGroupGift => fundingMode == WishFundingMode.groupGift;

  /// Part de l'objectif (le prix) déjà promise, entre 0 et 1 : bornée à 1
  /// quand le prix a baissé sous le total. Nulle hors cadeau commun, sans
  /// prix, ou quand la progression est cachée à l'utilisateur.
  double? get groupGiftRatio {
    final contributed = _visibleContributed;
    final target = price;
    if (contributed == null || target == null || target <= 0) {
      return null;
    }
    return (contributed / target).clamp(0, 1).toDouble();
  }

  /// Montant qu'il reste à promettre pour atteindre le prix, jamais négatif.
  /// Nul dans les mêmes cas que [groupGiftRatio].
  double? get groupGiftRemaining {
    final contributed = _visibleContributed;
    final target = price;
    if (contributed == null || target == null || target <= 0) {
      return null;
    }
    final remaining = target - contributed;
    // Amounts have at most 3 decimals: below that, the target is reached.
    return remaining < _amountTolerance ? 0 : remaining;
  }

  /// Le total promis atteint le prix (progression visible seulement).
  bool get isGroupGiftComplete => groupGiftRemaining == 0;

  double? get _visibleContributed =>
      isGroupGift ? groupGiftProgress?.contributed : null;

  static const _amountTolerance = 0.0005;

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
    WishFundingMode? fundingMode,
    Optional<String?>? potUrl,
    IList<WishContribution>? contributions,
    Optional<GroupGiftProgress?>? groupGiftProgress,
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
      fundingMode: fundingMode ?? this.fundingMode,
      potUrl: potUrl.orKeep(this.potUrl),
      contributions: contributions ?? this.contributions,
      groupGiftProgress: groupGiftProgress.orKeep(this.groupGiftProgress),
    );
  }
}
