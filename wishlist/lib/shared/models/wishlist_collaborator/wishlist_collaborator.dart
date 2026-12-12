import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:wishlist/shared/models/profile.dart';

part 'wishlist_collaborator.freezed.dart';
part 'wishlist_collaborator.g.dart';

/// Role of a collaborator in a wishlist. The owner is not a collaborator: it
/// stays `wishlists.id_owner`.
enum WishlistRole {
  editor,
  admin,
}

enum WishlistInvitationStatus {
  pending,
  accepted,
}

/// A row of `wishlist_collaborators`: an invitation (pending) or a member
/// (accepted) of a collaborative wishlist, with their profile.
@freezed
abstract class WishlistCollaborator with _$WishlistCollaborator {
  const factory WishlistCollaborator({
    @JsonKey(name: 'id') required String id,
    @JsonKey(name: 'wishlist_id') required int wishlistId,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'role') @Default(WishlistRole.editor) WishlistRole role,
    @JsonKey(name: 'status') required WishlistInvitationStatus status,
    @JsonKey(name: 'created_at') required DateTime createdAt,
    @JsonKey(name: 'profile', includeToJson: false) Profile? profile,
  }) = _WishlistCollaborator;

  const WishlistCollaborator._();

  factory WishlistCollaborator.fromJson(Map<String, dynamic> json) =>
      _$WishlistCollaboratorFromJson(json);

  /// Columns to select, with the profile of the collaborator. Explicit: a
  /// reader of a public list has no use for who invited whom, nor when they
  /// answered. The table has two foreign keys to profiles (user_id,
  /// invited_by): the hint picks one.
  static const selectColumns = 'id, wishlist_id, user_id, role, status, '
      'created_at, profile:profiles!$_userFkey(id, pseudo, avatar_url)';
  static const _userFkey = 'wishlist_collaborators_user_id_fkey';

  bool get isAccepted => status == WishlistInvitationStatus.accepted;
}
