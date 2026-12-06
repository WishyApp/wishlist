import 'package:flutter/foundation.dart';

@immutable
class Profile {
  const Profile({
    required this.id,
    required this.pseudo,
    this.avatarUrl,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      pseudo: json['pseudo'] as String,
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  final String id;
  final String pseudo;
  final String? avatarUrl;

  // Value equality: a reloaded wishlist with the same collaborators compares
  // equal, and does not rebuild what watches it.
  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.id == id &&
      other.pseudo == pseudo &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, pseudo, avatarUrl);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pseudo': pseudo,
      'avatar_url': avatarUrl,
    };
  }
}
