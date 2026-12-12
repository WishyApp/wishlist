import 'dart:async';
import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/infra/wishlists_realtime_provider.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/dialogs/wishlist_picker_dialog.dart';

/// How long the image of the wish may take to download before the form opens
/// without it.
const _imageDownloadTimeout = Duration(seconds: 10);

/// The local path of the image at an URL, from the cache the app displays
/// images with (`AppCachedNetworkImage`), which downloads it if needed: the
/// wish screen has usually loaded the image to copy already.
final cachedImagePathProvider = Provider<Future<String> Function(String url)>(
  (ref) => (url) async => (await DefaultCacheManager().getSingleFile(url)).path,
);

/// Copies [wish] into a wishlist of the user: asks which one, then opens the
/// creation form prefilled with the wish, where the user can still change it
/// before saving. Says where the copy went once it is saved.
///
/// [isMyWish] when the user is a member of the wishlist of [wish]: it is a
/// duplicate, its wishlist is preselected. Otherwise the wish of someone else
/// is added to the user's wishes.
///
/// The copy is a new wish, created like any other: nothing links it to
/// [wish], neither its bookings, its receipts, its favourite state, its
/// quantity nor its author. Its image is downloaded and passed to the form,
/// which uploads it again under the user's folder: two wishes never share an
/// image file, which is deleted with its wish. Its link is not previewed (see
/// `WishFormScreen.isCopy`).
Future<void> copyWish(
  BuildContext context,
  WidgetRef ref, {
  required Wish wish,
  required bool isMyWish,
}) async {
  final l10n = context.l10n;
  final cachedImagePath = ref.read(cachedImagePathProvider);
  final imageUrl = ref.read(wishServiceProvider).getWishImageUrl(wish.iconUrl);

  int? targetWishlistId;
  String? targetWishlistName;
  String? imagePath;

  await showWishlistPickerDialog(
    context,
    title: isMyWish ? l10n.duplicateWish : l10n.addToMyWishes,
    description: l10n.copyWishDescription,
    confirmButtonLabel: l10n.continueButton,
    emptyText: l10n.noWishlistToCopyTo,
    initialWishlistId: isMyWish ? wish.wishlistId : null,
    // Where the user can add a wish: the database lets every member do it
    isEligible: (wishlist, currentUserId) =>
        wishlist.isMember(currentUserId) && !wishlist.isClosed,
    onConfirm: (wishlistId) async {
      // Read before the download: the name of the wishlist the user chose
      targetWishlistName = ref
          .read(wishlistsRealtimeProvider)
          .value
          ?.where((wishlist) => wishlist.id == wishlistId)
          .firstOrNull
          ?.name;
      // While the confirm button spins
      imagePath = await _downloadImage(cachedImagePath, imageUrl);
      targetWishlistId = wishlistId;
    },
  );

  // Null when the dialog was dismissed, even during the download
  final wishlistId = targetWishlistId;
  if (wishlistId == null || !context.mounted) {
    return;
  }

  final price = wish.price;
  final created = await CreateWishRoute(
    wishlistId: wishlistId,
    name: wish.name,
    link: wish.linkUrl,
    description: wish.description,
    price: price?.toString(),
    // A currency only goes with a price: without one, the form keeps the
    // user's own currency
    currency: price == null ? null : wish.currency,
    isCopy: true,
    $extra: imagePath,
  ).push<bool>(context);

  // The form has uploaded the image, or was left: its copy is no longer needed
  final path = imagePath;
  if (path != null) {
    unawaited(File(path).delete().then((_) {}, onError: (Object _) {}));
  }

  final name = targetWishlistName;
  if ((created ?? false) && name != null && context.mounted) {
    showAppSnackBar(
      context,
      l10n.wishCopiedTo(name),
      type: SnackBarType.success,
    );
  }
}

/// A copy of the image at [url], taken from the image cache or downloaded.
///
/// A file of its own in [Directory.systemTemp], like the images of link
/// previews: the cache may remove or replace its file while the form is open.
/// Null without an image or when it cannot be fetched: the form then opens
/// without one.
Future<String?> _downloadImage(
  Future<String> Function(String url) cachedImagePath,
  String url,
) async {
  if (url.isEmpty) {
    return null;
  }
  try {
    final cached = File(
      await cachedImagePath(url).timeout(_imageDownloadTimeout),
    );
    final fileName = cached.uri.pathSegments.last;
    final dot = fileName.lastIndexOf('.');
    final extension = dot == -1 ? '' : fileName.substring(dot);
    final copy = await cached.copy(
      '${Directory.systemTemp.path}/wish_copy_'
      '${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    return copy.path;
  } on Object {
    return null;
  }
}
