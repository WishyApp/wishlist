import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishs/view/widgets/wish_form_app_bar.dart';
import 'package:wishlist/modules/wishs/view/widgets/wish_form_fields.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/infra/current_user_id_provider.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/link_preview_provider.dart';
import 'package:wishlist/shared/infra/repositories/wishlist/wishlist_streams_providers.dart';
import 'package:wishlist/shared/infra/wish_image_url_provider.dart';
import 'package:wishlist/shared/infra/wish_mutations_provider.dart';
import 'package:wishlist/shared/models/wish/create_request/wish_create_request.dart';
import 'package:wishlist/shared/models/wish/wish.dart';
import 'package:wishlist/shared/models/wish_prefill_data/wish_prefill_data.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/providers/wishlist_theme_provider.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/utils/double_extension.dart';
import 'package:wishlist/shared/utils/link_utils.dart';
import 'package:wishlist/shared/utils/optional.dart';
import 'package:wishlist/shared/utils/retry_providers_extension.dart';
import 'package:wishlist/shared/widgets/app_back_button.dart';
import 'package:wishlist/shared/widgets/dialogs/confirm_dialog.dart';
import 'package:wishlist/shared/widgets/error_page_with_back.dart';

class WishFormScreen extends ConsumerStatefulWidget {
  const WishFormScreen({
    super.key,
    required this.wishlistId,
    this.wish,
    this.prefill,
    this.sharedImagePath,
    this.isCopy = false,
  });

  final int wishlistId;
  final Wish? wish;
  final WishPrefillData? prefill;

  /// Image reçue via partage (chemin local), transmise par la route.
  final String? sharedImagePath;

  /// A copy of an existing wish, prefilled with it: its link is not previewed,
  /// so the copy keeps the image, name and price of the wish, or none, rather
  /// than those of the product page. A link the user enters instead still is.
  final bool isCopy;

  bool get isEditMode => wish != null;

  @override
  ConsumerState<WishFormScreen> createState() => _WishFormScreenState();
}

class _WishFormScreenState extends ConsumerState<WishFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _wishFormFieldsKey = GlobalKey<WishFormFieldsState>();

  late TextEditingController _nameInputController;
  late TextEditingController _priceInputController;
  late TextEditingController _quantityInputController;
  late TextEditingController _linkInputController;
  late TextEditingController _descriptionInputController;

  /// Pot link of a group gift: kept while the switch hides it, saved only if
  /// the switch is on.
  late final TextEditingController _potUrlInputController =
      TextEditingController(text: widget.wish?.potUrl ?? '');

  late bool _isFavourite;

  /// The group gift switch: friends pledge an amount instead of booking.
  late bool _isGroupGift = widget.wish?.isGroupGift ?? false;

  /// Quantity typed before the switch forced 1, put back if it is turned off.
  String? _quantityBeforeGroupGift;

  /// Friends the user can see pledged towards the wish: it stays a group
  /// gift, in its currency (the server checks it too, for the pledges the
  /// user cannot see).
  bool get _hasVisibleContributions {
    final wish = widget.wish;
    return wish != null &&
        wish.isGroupGift &&
        (wish.contributions.isNotEmpty ||
            (wish.groupGiftProgress?.contributors ?? 0) > 0);
  }

  /// A booked wish cannot become a group gift.
  bool get _hasVisibleBookings {
    final wish = widget.wish;
    return wish != null && !wish.isGroupGift && wish.takenByUser.isNotEmpty;
  }

  String? _groupGiftLockedReason(AppLocalizations l10n) {
    if (_hasVisibleContributions) {
      return l10n.groupGiftLockedByContributions;
    }
    if (_hasVisibleBookings) {
      return l10n.wishHasBookings;
    }
    return null;
  }

  void _onGroupGiftChanged(bool isGroupGift) {
    setState(() {
      _isGroupGift = isGroupGift;
      if (isGroupGift) {
        _quantityBeforeGroupGift = _quantityInputController.text;
        _quantityInputController.text = '1';
      } else if (_quantityBeforeGroupGift case final quantity?) {
        _quantityInputController.text = quantity;
        _quantityBeforeGroupGift = null;
      }
    });
  }

  /// Currency the user picked, null until they do: the form then follows the
  /// wish (edit), the prefill or the user's currency, which may still be
  /// loading when the form opens.
  String? _pickedCurrency;

  /// Currency of the price the link preview filled in, null if it did not.
  String? _previewCurrency;

  /// [watch]: true in build, false in an event handler.
  String _effectiveCurrency({required bool watch}) =>
      _pickedCurrency ??
      widget.wish?.currency ??
      _previewCurrency ??
      widget.prefill?.currency ??
      (watch
          ? ref.watch(viewerCurrencyProvider)
          : ref.read(viewerCurrencyProvider));

  /// Price as typed or prefilled, before any rounding, and what the field
  /// holds for it. Any change the form did not make itself
  /// (typing, paste) replaces it, see [_onPriceChanged]; a currency change
  /// re-rounds from [_priceSource], so a provisional currency never costs
  /// decimals.
  String _priceSource = '';
  bool _writingPrice = false;

  String _lastPriceText = '';

  /// Price of the wish when the form opened (edit mode).
  String? _initialPriceText;

  void _onPriceChanged() {
    final text = _priceInputController.text;
    // Selection and composing changes (a tap) are not edits.
    if (text == _lastPriceText) {
      return;
    }
    _lastPriceText = text;
    if (!_writingPrice) {
      _priceSource = text;
    }
  }

  /// True once the profile currency is known: until then the viewer currency
  /// is the phone's, only a guess. [watch]: true in build.
  bool _isCurrencyKnown({required bool watch}) =>
      _pickedCurrency != null ||
      widget.wish?.currency != null ||
      _previewCurrency != null ||
      widget.prefill?.currency != null ||
      (watch
              ? ref.watch(currentUserCurrencyProvider)
              : ref.read(currentUserCurrencyProvider))
          .hasValue;

  void _writePrice(String text) {
    final controller = _priceInputController;
    if (text == controller.text) {
      return;
    }
    _writingPrice = true;
    try {
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    } finally {
      _writingPrice = false;
    }
  }

  /// Rounds the price to the decimals of the effective currency, from the
  /// unrounded text, whatever made it change (pick, user currency loaded).
  /// Does nothing while the currency is only a guess.
  void _roundPriceField() {
    if (!_isCurrencyKnown(watch: false)) {
      return;
    }
    final rounded = roundPriceText(
      _priceSource,
      currencyDecimalDigits(_effectiveCurrency(watch: false)),
    );
    _writePrice(rounded);
  }

  void _onCurrencyChanged(String code) {
    setState(() => _pickedCurrency = code);
    _roundPriceField();
  }

  /// The preview wrote its price in the field like a paste, so
  /// [_priceSource] already holds it unrounded: rounding to the preview
  /// currency only changes the text shown, and [WishFormFields] still sees the
  /// preview price as untouched.
  void _onPreviewPriceApplied(String code) {
    setState(() => _previewCurrency = code);
    _roundPriceField();
  }

  File? _selectedImage;

  /// URL dont on charge la prévisualisation (og:image / titre). Mise à jour
  /// au collage et à la sortie du champ lien, pas à chaque frappe : sinon
  /// chaque caractère saisi déclencherait un appel Edge Function.
  String? _previewUrl;

  /// True = afficher l'image de la preview ; false = l'utilisateur l'a
  /// supprimée (redevient true à la sortie du champ lien ou au collage).
  bool _showPreviewImage = true;

  /// True si on est arrivé avec une image partagée (intent) : ne pas appeler
  /// l'Edge Function pour ce formulaire.
  bool _hadPendingSharedImage = false;

  /// The prefilled link of a copy ([WishFormScreen.isCopy]), never previewed.
  String? _linkNotToPreview;
  FocusNode? _linkFocusNode;

  /// L'Edge Function n'est appelée que s'il y a un lien à prévisualiser,
  /// aucune image déjà fournie (partage ou utilisateur) et si l'utilisateur
  /// n'a pas supprimé la preview.
  bool get _shouldFetchPreview =>
      !widget.isEditMode &&
      _previewUrl != null &&
      _previewUrl != _linkNotToPreview &&
      _selectedImage == null &&
      !_hadPendingSharedImage &&
      _showPreviewImage;

  @override
  void initState() {
    super.initState();

    final wish = widget.wish;
    if (wish != null) {
      // Mode édition : initialiser avec les valeurs du wish
      final price = wish.price;
      _nameInputController = TextEditingController(text: wish.name);
      _priceSource = price.toStringWithout0OrEmpty();
      _initialPriceText = _priceSource;
      _priceInputController = TextEditingController(text: _priceSource);
      _roundPriceField();
      _quantityInputController =
          TextEditingController(text: wish.quantity.toString());
      _linkInputController = TextEditingController(text: wish.linkUrl);
      _descriptionInputController =
          TextEditingController(text: wish.description);
      _isFavourite = wish.isFavourite;
    } else {
      // Mode création : préremplissage si fourni (partage, deep link), sinon
      // vide
      final prefill = widget.prefill;
      _nameInputController = TextEditingController(
        text: truncateWishName(prefill?.name ?? ''),
      );
      _priceSource = (prefill?.price).toStringWithout0OrEmpty();
      _priceInputController = TextEditingController(text: _priceSource);
      _roundPriceField();
      _quantityInputController = TextEditingController(text: '1');
      _linkInputController =
          TextEditingController(text: cleanWishLink(prefill?.linkUrl ?? ''));
      _descriptionInputController =
          TextEditingController(text: prefill?.description ?? '');
      _isFavourite = false;

      final prefillLink = _linkInputController.text;
      if (widget.isCopy) {
        // As _refreshPreviewUrl cleans it when the link field is left
        _linkNotToPreview = cleanWishLink(prefillLink);
      } else {
        _previewUrl = prefillLink.isEmpty ? null : prefillLink;
      }
      _linkFocusNode = FocusNode();
      _linkFocusNode!.addListener(_onLinkFocusChange);

      // Image reçue via partage : affichée d'office, et pas d'appel à
      // l'Edge Function pour ce formulaire.
      final sharedPath = widget.sharedImagePath;
      if (sharedPath != null && File(sharedPath).existsSync()) {
        _selectedImage = File(sharedPath);
        _hadPendingSharedImage = true;
      }
    }

    _lastPriceText = _priceInputController.text;
    _priceInputController.addListener(_onPriceChanged);
  }

  void _onLinkFocusChange() {
    if (_linkFocusNode?.hasFocus == false) {
      _refreshPreviewUrl();
    }
  }

  /// Relance la prévisualisation sur le lien saisi (collage ou sortie du
  /// champ), après l'avoir nettoyé (cleanWishLink). Réaffiche aussi l'image
  /// si l'utilisateur l'avait supprimée.
  void _refreshPreviewUrl() {
    if (!mounted || widget.isEditMode) {
      return;
    }
    // Couvre aussi les liens collés depuis le menu du clavier, qui ne passent
    // pas par le bouton coller.
    final url = cleanWishLink(_linkInputController.text);
    if (url != _linkInputController.text.trim()) {
      _linkInputController.text = url;
    }
    setState(() {
      _previewUrl = url.isEmpty ? null : url;
      _showPreviewImage = true;
    });
  }

  /// Preview déjà chargée par le build (même clé de provider), sans
  /// déclencher d'appel réseau. Seulement si elle correspond au lien qui sera
  /// enregistré : sinon le wish aurait le lien B avec l'image du lien A.
  LinkPreviewData? _readPreviewDataFor(String link) {
    if (!_shouldFetchPreview || _previewUrl != link.trim()) {
      return null;
    }
    return ref.read(linkPreviewDataProvider(_previewUrl!)).value;
  }

  void _onImageSelected(File? imageFile) {
    setState(() {
      _selectedImage = imageFile;
      if (imageFile == null) {
        _showPreviewImage = false;
        // L'image partagée a été retirée : la preview (Edge Function) redevient
        // possible pour un nouveau lien.
        _hadPendingSharedImage = false;
      }
    });
  }

  bool _validateQuantity(int? quantity) {
    if (!widget.isEditMode || _isGroupGift) {
      return true;
    }
    if (quantity == null) {
      return true;
    }

    final wish = widget.wish;
    if (wish == null) {
      return true;
    }

    // La quantité ne peut pas être inférieure à la quantité déjà réservée
    if (quantity < wish.totalBookedQuantity) {
      showAppSnackBar(
        context,
        context.l10n.quantityCannotBeLowerThanBooked(
          wish.totalBookedQuantity,
        ),
        type: SnackBarType.error,
      );
      return false;
    }

    return true;
  }

  /// Set synchronously: the mutation only turns loading once it starts, after
  /// awaits (currency, wishlist) a second tap could otherwise save twice.
  bool _isSubmitting = false;

  Future<void> _onSubmit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await _submit();
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _submit() async {
    // Chaque enregistrement part avec un lien nettoyé, y compris en
    // modification et pour un lien collé depuis le clavier sans quitter le
    // champ.
    final cleanedLink = cleanWishLink(_linkInputController.text);
    if (cleanedLink != _linkInputController.text) {
      _linkInputController.text = cleanedLink;
    }

    // Activer la validation automatique après la première tentative
    _wishFormFieldsKey.currentState?.enableAutovalidation();

    if (!_formKey.currentState!.validate()) {
      // Le message d'erreur du champ est masqué (AppTextField) : le snackbar
      // nomme le champ fautif.
      showAppSnackBar(
        context,
        validateWishLink(cleanedLink, context.l10n) ??
            (_isGroupGift
                ? validateWishLink(_potUrlInputController.text, context.l10n)
                : null) ??
            context.l10n.wishNameError,
        type: SnackBarType.error,
      );
      return;
    }

    final name = _nameInputController.text;
    final price = _priceSource.replaceAll(',', '.');
    // A group gift is one item (the switch forces it in the field too)
    final quantity =
        _isGroupGift ? 1 : int.tryParse(_quantityInputController.text);
    final link = _linkInputController.text;
    final description = _descriptionInputController.text;

    // The price is the target of a group gift
    if (_isGroupGift && (double.tryParse(price) ?? 0) <= 0) {
      showAppSnackBar(
        context,
        context.l10n.groupGiftNeedsPrice,
        type: SnackBarType.error,
      );
      return;
    }

    if (!_validateQuantity(quantity)) {
      return;
    }

    if (widget.isEditMode) {
      await _updateWish(name, price, quantity, link, description);
    } else {
      await _createWish(name, price, quantity, link, description);
    }
  }

  /// The pot link to save: none unless the switch is on.
  String? get _potUrlToSave {
    final url = _potUrlInputController.text.trim();
    return _isGroupGift && url.isNotEmpty ? url : null;
  }

  WishFundingMode get _fundingModeToSave =>
      _isGroupGift ? WishFundingMode.groupGift : WishFundingMode.booking;

  /// The explicit choice, else the prefilled one, else the user's currency:
  /// waited for a moment if it is still loading, so a wish saved right away
  /// does not get the device country's currency.
  Future<String> _currencyToSave() async {
    final explicit =
        _pickedCurrency ?? _previewCurrency ?? widget.prefill?.currency;
    if (explicit != null) {
      return explicit;
    }
    final userId = ref.read(currentUserIdProvider);
    try {
      if (userId != null) {
        return await ref
            .read(userCurrencyProvider(userId).future)
            .timeout(const Duration(seconds: 2));
      }
    } on Object {
      // Falls back to the currency shown in the form.
    }
    return _effectiveCurrency(watch: false);
  }

  Future<void> _createWish(
    String name,
    String price,
    int? quantity,
    String link,
    String description,
  ) async {
    final imageFile = _selectedImage ?? _readPreviewDataFor(link)?.image;

    try {
      // Dans le try : hors ligne ou stream en erreur, l'utilisateur doit avoir
      // un retour (showGenericError) au lieu d'un formulaire figé.
      final wishlist = await ref.read(
        watchWishlistByIdProvider(widget.wishlistId).future,
      );

      if (wishlist == null) {
        if (mounted) {
          showAppSnackBar(
            context,
            context.l10n.wishlistDeleted,
            type: SnackBarType.error,
          );
        }
        return;
      }

      final currency = await _currencyToSave();
      if (!mounted) {
        return;
      }

      final wish = WishCreateRequest(
        name: name,
        price: double.tryParse(
          roundPriceText(price, currencyDecimalDigits(currency)),
        ),
        quantity: quantity,
        description: description,
        wishlistId: widget.wishlistId,
        // The current user, owner or collaborator (the database checks it)
        updatedBy: ref.read(currentUserIdProvider) ?? wishlist.idOwner,
        currency: currency,
        linkUrl: link,
        isFavourite: _isFavourite,
        fundingMode: _fundingModeToSave,
        potUrl: _potUrlToSave,
      );

      final notifier = ref.read(wishMutationsProvider.notifier);
      if (imageFile != null) {
        await notifier.createWithImage(
          request: wish,
          imageFile: imageFile,
        );
      } else {
        await notifier.create(wish);
      }

      if (mounted) {
        // True: the wish was created, for a screen awaiting the form
        context.pop(true);
      }
    } catch (e, stackTrace) {
      if (mounted) {
        showGenericError(context, error: e, stackTrace: stackTrace);
      }
    }
  }

  Future<void> _updateWish(
    String name,
    String price,
    int? quantity,
    String link,
    String description,
  ) async {
    final wish = widget.wish;
    if (wish == null) {
      return;
    }

    final currency = _pickedCurrency ?? wish.currency;
    // An untouched price keeps its stored value: a legacy price with more
    // decimals than the currency is not rounded by a save that did not edit it.
    final untouched =
        _pickedCurrency == null && _priceSource == _initialPriceText;
    final priceValue = untouched
        ? wish.price
        : price.isEmpty
            ? null
            : double.parse(
                roundPriceText(price, currencyDecimalDigits(currency)),
              );
    final priceOptional = Optional<double?>.value(priceValue);

    final wishToUpdate = wish.copyWith(
      name: name,
      price: priceOptional,
      quantity: quantity,
      currency: _pickedCurrency,
      description: description,
      linkUrl: link,
      isFavourite: _isFavourite,
      fundingMode: _fundingModeToSave,
      potUrl: Optional.value(_potUrlToSave),
    );

    final hasRemovedImage =
        _wishFormFieldsKey.currentState?.hasRemovedExistingImage ?? false;
    final notifier = ref.read(wishMutationsProvider.notifier);

    try {
      // Utiliser updateWithImage pour tous les cas où l'image change
      if (_selectedImage != null || hasRemovedImage) {
        await notifier.updateWithImage(
          wish: wishToUpdate,
          imageFile: _selectedImage,
          deleteImage: hasRemovedImage && _selectedImage == null,
        );
      } else {
        // Sinon, update sans changement d'image
        await notifier.update(wishToUpdate);
      }

      if (mounted) {
        showAppSnackBar(
          context,
          context.l10n.updateSuccess,
          type: SnackBarType.success,
        );
        context.pop();
      }
    } catch (e, stackTrace) {
      if (mounted) {
        showGenericError(context, error: e, stackTrace: stackTrace);
      }
    }
  }

  void _onDeleteWish(BuildContext context) {
    final l10n = context.l10n;
    final wish = widget.wish;
    if (wish == null) {
      return;
    }

    showConfirmDialog(
      context,
      title: l10n.deleteWish,
      explanation: l10n.deleteWishConfirmationMessage,
      onConfirm: () async {
        try {
          await ref.read(wishMutationsProvider.notifier).delete(
                wish.id,
                iconUrl: wish.iconUrl,
              );

          if (context.mounted) {
            showAppSnackBar(
              context,
              l10n.deleteWishSuccess,
              type: SnackBarType.success,
            );
            // The `received-on` day of the list the wish was opened from is
            // not carried here: it would have to go through the consult and
            // edit routes
            WishlistRoute(wishlistId: widget.wishlistId).go(context);
          }
        } catch (e, stackTrace) {
          if (context.mounted) {
            showGenericError(context, error: e, stackTrace: stackTrace);
          }
        }
      },
    );
  }

  @override
  void dispose() {
    if (widget.wish == null) {
      _linkFocusNode?.removeListener(_onLinkFocusChange);
      _linkFocusNode?.dispose();
    }
    _nameInputController.dispose();
    _priceInputController.dispose();
    _quantityInputController.dispose();
    _linkInputController.dispose();
    _descriptionInputController.dispose();
    _potUrlInputController.dispose();

    super.dispose();
  }

  /// The preview price only fills the form together with its currency: not
  /// when editing, nor when the user explicitly picked another currency.
  double? _previewPriceToFill(LinkPreviewData? preview) {
    if (widget.isEditMode || preview?.price == null) {
      return null;
    }
    final picked = _pickedCurrency;
    if (picked != null && picked != preview!.currency) {
      return null;
    }
    return preview!.price;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref
      ..listen(viewerCurrencyProvider, (_, __) => _roundPriceField())
      ..listen(currentUserCurrencyProvider, (_, __) => _roundPriceField());
    final previewAsync = _shouldFetchPreview
        ? ref.watch(linkPreviewDataProvider(_previewUrl!))
        : null;
    final previewData = previewAsync?.value;
    final imageToDisplay = _selectedImage ?? previewData?.image;
    final isPreviewImageLoading =
        (previewAsync?.isLoading ?? false) && imageToDisplay == null;

    final wishlistThemeAsync = ref.watch(
      wishlistThemeProvider(
        widget.wishlistId,
      ),
    );
    final wish = widget.wish;
    final wishImageUrl = widget.isEditMode && wish != null
        ? ref.watch(
            wishImageUrlProvider(
              (
                imagePath: wish.iconUrl,
                thumbnail: false,
              ),
            ),
          )
        : null;

    final isLoading =
        ref.watch(wishMutationsProvider).isLoading || _isSubmitting;

    return wishlistThemeAsync.when(
      data: (wishlistTheme) {
        return Theme(
          data: wishlistTheme,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: WishFormAppBar(
              title: widget.isEditMode
                  ? l10n.editWishBottomSheetTitle
                  : l10n.createWishBottomSheetTitle,
              backgroundColor: wishlistTheme.primaryColor,
              isFavourite: _isFavourite,
              onFavouriteTap: ({required isLiked}) async {
                setState(() {
                  _isFavourite = !isLiked;
                });
                return !isLiked;
              },
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20).copyWith(top: 0),
                      child: WishFormFields(
                        key: _wishFormFieldsKey,
                        formKey: _formKey,
                        nameController: _nameInputController,
                        priceController: _priceInputController,
                        quantityController: _quantityInputController,
                        linkController: _linkInputController,
                        descriptionController: _descriptionInputController,
                        onImageSelected: _onImageSelected,
                        currency: _effectiveCurrency(watch: true),
                        onCurrencyChanged: _onCurrencyChanged,
                        maxPriceDecimals:
                            _isCurrencyKnown(watch: true) ? null : 3,
                        wishlistColor: wishlistTheme.primaryColor,
                        linkFocusNode: _linkFocusNode,
                        onLinkPasted: _refreshPreviewUrl,
                        existingImageUrl: wishImageUrl,
                        initialImageFile: imageToDisplay,
                        isPreviewImageLoading: isPreviewImageLoading,
                        initialNameFromPreview: previewData?.title,
                        initialPriceFromPreview:
                            _previewPriceToFill(previewData),
                        currencyFromPreview: previewData?.currency,
                        previewLink: _previewUrl,
                        priceSource: () => _priceSource,
                        onPreviewPriceApplied: _onPreviewPriceApplied,
                        onPreviewPriceCleared: () =>
                            setState(() => _previewCurrency = null),
                        potUrlController: _potUrlInputController,
                        isGroupGift: _isGroupGift,
                        onGroupGiftChanged: _groupGiftLockedReason(l10n) == null
                            ? _onGroupGiftChanged
                            : null,
                        groupGiftLockedReason: _groupGiftLockedReason(l10n),
                        isCurrencyLocked: _hasVisibleContributions,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      spacing: 12,
                      children: [
                        if (widget.isEditMode)
                          Builder(
                            builder: (dialogContext) => SecondaryButton(
                              text: l10n.deleteWish,
                              onPressed: () => _onDeleteWish(dialogContext),
                              style: BaseButtonStyle.large,
                              isStretched: true,
                              isLoading: isLoading,
                            ),
                          ),
                        PrimaryButton(
                          text:
                              widget.isEditMode ? l10n.save : l10n.createButton,
                          onPressed: _onSubmit,
                          style: BaseButtonStyle.large,
                          isStretched: true,
                          isLoading: isLoading,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: AppBackButton.implied(context),
          backgroundColor: AppColors.background,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      // A wishlist that cannot be seen comes as null, not as a not found error
      error: (error, _) => ErrorPageWithBack.failure(
        error: error,
        onRetry: () =>
            ref.retryFailed([watchWishlistByIdProvider(widget.wishlistId)]),
        isRetrying:
            ref.isRetryingAny([watchWishlistByIdProvider(widget.wishlistId)]),
      ),
    );
  }
}
