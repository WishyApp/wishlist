import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/shared/infra/user_service.dart';

abstract class Updatable {
  String get updatedBy;
  DateTime get updatedAt;

  Updatable copyWith({String? updatedBy, DateTime? updatedAt});
}

Future<T> updateEntity<T extends Updatable>(
  T entity,
  Ref ref,
  Future<T> Function(T updatedEntity) updateFunction, {
  // For a caller that already awaited: the Ref may be dead by then
  String? updatedBy,
}) async {
  updatedBy ??= ref.read(userServiceProvider).getCurrentUserId();
  final updatedAt = DateTime.now();

  final updatedEntity = entity.copyWith(
    updatedBy: updatedBy,
    updatedAt: updatedAt,
  ) as T;

  return updateFunction(updatedEntity);
}
