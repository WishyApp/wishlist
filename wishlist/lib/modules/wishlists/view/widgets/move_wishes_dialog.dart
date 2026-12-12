import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/widgets/dialogs/wishlist_picker_dialog.dart';

/// Asks for the wishlist to move wishes of [currentWishlistId] to.
///
/// Offers only the user's own wishlists without collaborators, other than the
/// current one: a wish never enters or leaves a collaborative wishlist.
Future<void> showMoveWishesDialog(
  BuildContext context, {
  required int currentWishlistId,
  required int wishCount,
  required Future<void> Function(int targetWishlistId) onConfirm,
  String? dialogTitle,
  String? description,
  String? confirmButtonLabel,
}) {
  final l10n = context.l10n;
  return showWishlistPickerDialog(
    context,
    title: dialogTitle ?? l10n.moveWishes,
    description: description ?? l10n.selectDestinationWishlist(wishCount),
    confirmButtonLabel: confirmButtonLabel ?? l10n.moveButton,
    emptyText: l10n.noOtherWishlistsAvailable,
    isEligible: (wishlist, currentUserId) =>
        wishlist.id != currentWishlistId &&
        wishlist.isOwnedBy(currentUserId) &&
        wishlist.collaborators.isEmpty,
    onConfirm: onConfirm,
  );
}
