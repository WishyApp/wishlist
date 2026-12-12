import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wishlist/shared/infra/utils/update_entity.dart';
import 'package:wishlist/shared/models/wishlist_collaborator/wishlist_collaborator.dart';

part 'wishlist.freezed.dart';
part 'wishlist.g.dart';

@Freezed(copyWith: false)
abstract class Wishlist with _$Wishlist implements Updatable {
  const factory Wishlist({
    @JsonKey(name: 'id') required int id,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'name') required String name,
    @JsonKey(name: 'id_owner') required String idOwner,
    @JsonKey(name: 'color') required String color,
    @JsonKey(name: 'icon_url') String? iconUrl,
    @JsonKey(name: 'is_closed') @Default(false) bool isClosed,
    @JsonKey(name: 'end_date') DateTime? endDate,
    @JsonKey(name: 'can_owner_see_taken_wish')
    @Default(false)
    bool canOwnerSeeTakenWish,
    @JsonKey(name: 'visibility')
    @Default(WishlistVisibility.private)
    WishlistVisibility visibility,
    @JsonKey(name: 'order') required int order,
    @JsonKey(name: 'updated_by') required String updatedBy,
    @JsonKey(name: 'updated_at') required DateTime updatedAt,

    /// Collaborators the current user can read: every row (pending included)
    /// for a member, the accepted ones for another reader. Read only.
    @JsonKey(name: 'collaborators', includeToJson: false)
    @Default(<WishlistCollaborator>[])
    List<WishlistCollaborator> collaborators,

    /// Place of the wishlist among the wishlists of the user whose list is
    /// shown, when they are a collaborator of it: [order] is the owner's.
    /// Set by the repository, never sent.
    @JsonKey(name: 'viewer_order', includeToJson: false) int? viewerOrder,
  }) = _Wishlist;

  const Wishlist._();

  factory Wishlist.fromJson(Map<String, dynamic> json) =>
      _$WishlistFromJson(json);

  /// Columns to select: the wishlist and its collaborators with their
  /// profiles (the table has two foreign keys to profiles, the hint picks
  /// user_id).
  static const selectColumns = '*, collaborators:wishlist_collaborators('
      '${WishlistCollaborator.selectColumns})';

  /// Règle unique « réservations masquées pour cet utilisateur » : le
  /// propriétaire et les collaborateurs (invités compris) d'une wishlist qui
  /// ne leur montre pas les réservations. Ils sont tous co-bénéficiaires.
  bool hidesBookingsFrom(String? userId) {
    if (userId == null) {
      return false;
    }
    final collaborator = collaboratorOf(userId);
    // An invitee reads no booking, whatever the setting
    // (can_read_wish_bookings)
    if (collaborator != null && !collaborator.isAccepted) {
      return true;
    }
    return (userId == idOwner || collaborator != null) && !canOwnerSeeTakenWish;
  }

  /// The collaborator row of [userId], pending or accepted, if any.
  WishlistCollaborator? collaboratorOf(String? userId) {
    if (userId == null) {
      return null;
    }
    for (final collaborator in collaborators) {
      if (collaborator.userId == userId) {
        return collaborator;
      }
    }
    return null;
  }

  List<WishlistCollaborator> get acceptedCollaborators =>
      collaborators.where((c) => c.isAccepted).toList();

  /// Has at least one accepted collaborator: shown as a collaborative
  /// wishlist.
  bool get isCollaborative => collaborators.any((c) => c.isAccepted);

  bool isOwnedBy(String? userId) => userId != null && userId == idOwner;

  /// The owner or an accepted collaborator: edits the wishes of the wishlist.
  bool isMember(String? userId) =>
      isOwnedBy(userId) || (collaboratorOf(userId)?.isAccepted ?? false);

  /// Place of the wishlist in the list of the user it is shown for.
  int get displayOrder => viewerOrder ?? order;

  @override
  Wishlist copyWith({
    String? name,
    String? color,
    String? iconUrl,
    bool? isClosed,
    DateTime? endDate,
    bool? canOwnerSeeTakenWish,
    WishlistVisibility? visibility,
    int? order,
    String? updatedBy,
    DateTime? updatedAt,
  }) {
    return Wishlist(
      id: id,
      createdAt: createdAt,
      name: name ?? this.name,
      idOwner: idOwner,
      color: color ?? this.color,
      iconUrl: iconUrl ?? this.iconUrl,
      isClosed: isClosed ?? this.isClosed,
      endDate: endDate ?? this.endDate,
      canOwnerSeeTakenWish: canOwnerSeeTakenWish ?? this.canOwnerSeeTakenWish,
      visibility: visibility ?? this.visibility,
      order: order ?? this.order,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      collaborators: collaborators,
      viewerOrder: viewerOrder,
    );
  }
}

enum WishlistVisibility {
  private,
  public,
}
