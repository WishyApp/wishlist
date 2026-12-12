import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/wish_service.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/widgets/dialogs/wishlist_picker_dialog.dart';

/// How long the image of the wish may take to download before the form opens
/// without it.
const _imageDownloadTimeout = Duration(seconds: 10);

/// Copies [wish] into a wishlist of the user: asks which one, then opens the
/// creation form prefilled with the wish, where the user can still change it
/// before saving.
///
/// [isMyWish] when the user is a member of the wishlist of [wish]: it is a
/// duplicate, its wishlist is preselected. Otherwise the wish of someone else
/// is added to the user's wishes.
///
/// The copy is a new wish, created like any other: nothing links it to
/// [wish], neither its bookings, its receipts, its favourite state nor its
/// author. Its image is downloaded and passed to the form, which uploads it
/// again under the user's folder: two wishes never share an image file, which
/// is deleted with its wish.
Future<void> copyWish(
  BuildContext context,
  WidgetRef ref, {
  required Wish wish,
  required bool isMyWish,
}) async {
  final l10n = context.l10n;
  final imageUrl = ref.read(wishServiceProvider).getWishImageUrl(wish.iconUrl);

  int? targetWishlistId;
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
      // While the confirm button spins
      imagePath = await _downloadImage(imageUrl);
      targetWishlistId = wishlistId;
    },
  );

  // Null when the dialog was dismissed, even during the download
  final wishlistId = targetWishlistId;
  if (wishlistId == null || !context.mounted) {
    return;
  }

  await CreateWishRoute(
    wishlistId: wishlistId,
    name: wish.name,
    link: wish.linkUrl,
    description: wish.description,
    price: wish.price?.toString(),
    currency: wish.currency,
    $extra: imagePath,
  ).push<void>(context);
}

/// The local path of the image at [url], taken from the image cache the app
/// displays images with (the wish screen has usually loaded it already) or
/// downloaded. Null without an image or when it cannot be fetched: the form
/// then opens without it, and previews the link of the wish instead, if any.
Future<String?> _downloadImage(String url) async {
  if (url.isEmpty) {
    return null;
  }
  try {
    final file = await DefaultCacheManager()
        .getSingleFile(url)
        .timeout(_imageDownloadTimeout);
    return file.path;
  } on Object {
    return null;
  }
}
