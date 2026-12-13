import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/wishs/view/widgets/image_upload_field.dart';
import 'package:wishlist/shared/currency/currencies.dart';
import 'package:wishlist/shared/infra/currency_providers.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/utils/app_image_cropper.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/utils/double_extension.dart';
import 'package:wishlist/shared/utils/formatters.dart';
import 'package:wishlist/shared/utils/link_utils.dart';
import 'package:wishlist/shared/widgets/app_switch.dart';
import 'package:wishlist/shared/widgets/currency_picker_sheet.dart';
import 'package:wishlist/shared/widgets/group_gift_icon.dart';
import 'package:wishlist/shared/widgets/image_options_bottom_sheet.dart';
import 'package:wishlist/shared/widgets/text_form_fields/app_text_field.dart';
import 'package:wishlist/shared/widgets/text_form_fields/formatters/decimal_text_input_formatter.dart';
import 'package:wishlist/shared/widgets/text_form_fields/validators/not_null_validator.dart';

const _smallGap = Gap(8);
const _columnSpacing = 16.0;
const wishNameMaxLength = 80;

/// Same limit as the wishs_link_url_max_length constraint in the database.
const wishLinkMaxLength = 2048;

/// Refuses a link longer than [wishLinkMaxLength], counted in code points like
/// `char_length` in the database. The field counter counts characters as
/// displayed (graphemes), so with combined emoji it can show less than this.
String? validateWishLink(String? value, AppLocalizations l10n) =>
    (value?.trim().runes.length ?? 0) > wishLinkMaxLength
        ? l10n.wishLinkTooLong
        : null;

/// image_picker's error codes when the user refuses the photo or camera
/// permission.
const _permissionDeniedCodes = ['photo_access_denied', 'camera_access_denied'];

/// Ramène un nom prérempli (partage, titre de page) à [wishNameMaxLength]
/// caractères : la limite du champ ne s'applique qu'à la saisie au clavier.
String truncateWishName(String name) {
  final trimmed = name.trim();
  if (trimmed.length <= wishNameMaxLength) {
    return trimmed;
  }
  return trimmed.substring(0, wishNameMaxLength).trimRight();
}

/// Formulaire de création/édition de wish
class WishFormFields extends StatefulWidget {
  const WishFormFields({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.priceController,
    required this.quantityController,
    required this.linkController,
    required this.descriptionController,
    required this.onImageSelected,
    required this.wishlistColor,
    required this.currency,
    required this.onCurrencyChanged,
    this.maxPriceDecimals,
    this.linkFocusNode,
    this.onLinkPasted,
    this.existingImageUrl,
    this.initialImageFile,
    this.isPreviewImageLoading = false,
    this.initialNameFromPreview,
    this.initialPriceFromPreview,
    this.currencyFromPreview,
    this.previewLink,
    this.priceSource,
    this.onPreviewPriceApplied,
    this.onPreviewPriceCleared,
    this.potUrlController,
    this.isGroupGift = false,
    this.onGroupGiftChanged,
    this.groupGiftLockedReason,
    this.isCurrencyLocked = false,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController priceController;
  final TextEditingController quantityController;
  final TextEditingController linkController;
  final TextEditingController descriptionController;
  final ValueChanged<File?> onImageSelected;
  final Color wishlistColor;

  /// ISO code of the price's currency.
  final String currency;

  /// Decimals the price field accepts; null follows [currency]. The screen
  /// widens it while the currency is only a guess.
  final int? maxPriceDecimals;
  final ValueChanged<String> onCurrencyChanged;

  /// FocusNode du champ lien, possédé par l'écran parent.
  final FocusNode? linkFocusNode;

  /// Appelé quand l'utilisateur colle un lien via le bouton.
  final VoidCallback? onLinkPasted;

  final String? existingImageUrl;

  /// Image reçue via partage (ex. Amazon) : affichée dans le formulaire.
  final File? initialImageFile;

  /// True pendant le chargement de l'aperçu du lien (og:image / Microlink).
  final bool isPreviewImageLoading;

  /// Titre de la page (og:title) : préremplit le nom quand vide.
  final String? initialNameFromPreview;

  /// Prix de la page : préremplit le prix quand vide.
  final double? initialPriceFromPreview;

  /// Devise de [initialPriceFromPreview].
  final String? currencyFromPreview;

  /// Lien dont vient la preview : quand il change, un prix rempli par la
  /// preview précédente et resté intact est retiré.
  final String? previewLink;

  /// Prix d'origine, avant l'arrondi que l'écran applique au champ selon la
  /// devise. Sert à juger si le prix de la preview a été retouché : un arrondi
  /// fait par l'écran ne change que le texte affiché, pas ce prix, et ne
  /// compte donc pas comme une retouche. Null : le texte du champ.
  final ValueGetter<String>? priceSource;

  /// Appelé (après le frame) quand le prix de la preview a rempli le champ,
  /// avec sa devise.
  final ValueChanged<String>? onPreviewPriceApplied;

  /// Appelé quand l'utilisateur vide le prix rempli par la preview.
  final VoidCallback? onPreviewPriceCleared;

  /// Link of the pot of a group gift, owned by the screen so that it keeps
  /// its text while the switch hides it. Null: no group gift block.
  final TextEditingController? potUrlController;

  /// The group gift switch is on: friends pledge an amount instead of booking.
  final bool isGroupGift;

  /// Null when the switch cannot change ([groupGiftLockedReason] tells why).
  /// It cannot be turned on without a positive price either.
  final ValueChanged<bool>? onGroupGiftChanged;

  /// Why the switch cannot change, shown under it.
  final String? groupGiftLockedReason;

  /// Friends pledged in this currency: it cannot change.
  final bool isCurrencyLocked;

  @override
  State<WishFormFields> createState() => WishFormFieldsState();
}

class WishFormFieldsState extends State<WishFormFields> {
  File? _selectedImage;
  bool _hasRemovedExistingImage = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  late final FocusNode _dummyFocusNode = FocusNode(skipTraversal: true);

  bool get hasRemovedExistingImage => _hasRemovedExistingImage;

  @override
  void initState() {
    super.initState();
    if (widget.initialImageFile != null) {
      _selectedImage = widget.initialImageFile;
    }
    if (widget.initialNameFromPreview != null &&
        widget.initialNameFromPreview!.isNotEmpty &&
        widget.nameController.text.trim().isEmpty) {
      widget.nameController.text =
          truncateWishName(widget.initialNameFromPreview!);
    }
    _applyPreviewPrice();
    // Read now, not lazily: a lazy read would first happen in
    // _onPriceChanged, after the change, and miss it.
    _hadPositivePrice = _hasPositivePrice;
    widget.priceController.addListener(_onPriceChanged);
  }

  /// Dernier prix de preview vu : un prix vidé par l'utilisateur n'est pas
  /// rempli de nouveau tant que la preview ne propose pas un autre montant.
  double? _lastSeenPreviewPrice;
  bool _priceFromPreview = false;

  /// Texte et devise du prix rempli par la preview, tant que l'utilisateur n'y
  /// a pas touché (null dès que le texte change ou que le prix est retiré).
  String? _previewText;
  String? _previewPriceCurrency;

  /// Le prix d'origine plutôt que le texte du champ, que l'écran arrondit.
  String get _currentPriceSource =>
      (widget.priceSource?.call() ?? widget.priceController.text).trim();

  bool get _isPreviewPriceUntouched =>
      _previewText != null && _currentPriceSource == _previewText;

  /// Vide le prix de la preview et abandonne sa devise.
  void _discardPreviewPrice() {
    _previewText = null;
    _previewPriceCurrency = null;
    // La preview peut de nouveau remplir ce montant (ex. retour à sa devise).
    _lastSeenPreviewPrice = null;
    if (_priceFromPreview) {
      // Le listener signalera la devise abandonnée.
      widget.priceController.clear();
    }
  }

  void _applyPreviewPrice() {
    final price = widget.initialPriceFromPreview;
    final currency = widget.currencyFromPreview;
    if (price == null || currency == null) {
      return;
    }
    final isNew = price != _lastSeenPreviewPrice;
    _lastSeenPreviewPrice = price;
    if (!isNew || widget.priceController.text.trim().isNotEmpty) {
      return;
    }
    widget.priceController.text = price.toStringWithout0OrEmpty();
    _priceFromPreview = true;
    _previewText = widget.priceController.text.trim();
    _previewPriceCurrency = currency;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onPreviewPriceApplied?.call(currency);
      }
    });
  }

  /// The price is a positive amount: the group gift switch can be turned on.
  bool get _hasPositivePrice =>
      (double.tryParse(_currentPriceSource.replaceAll(',', '.')) ?? 0) > 0;
  late bool _hadPositivePrice;

  // Ajouté après le listener de l'écran (initState du parent avant le nôtre) :
  // [WishFormFields.priceSource] est déjà à jour ici.
  void _onPriceChanged() {
    if (_hasPositivePrice != _hadPositivePrice) {
      setState(() => _hadPositivePrice = _hasPositivePrice);
    }
    if (_previewText != null && _currentPriceSource != _previewText) {
      _previewText = null;
      _previewPriceCurrency = null;
    }
    if (_priceFromPreview && widget.priceController.text.trim().isEmpty) {
      _priceFromPreview = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onPreviewPriceCleared?.call();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant WishFormFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newFile = widget.initialImageFile;
    final oldFile = oldWidget.initialImageFile;
    if (newFile != null && newFile.path != _selectedImage?.path) {
      setState(() => _selectedImage = newFile);
    } else if (newFile == null &&
        oldFile != null &&
        _selectedImage?.path == oldFile.path) {
      // L'image affichée venait du parent (preview du lien précédent) et il
      // n'en fournit plus : on la retire pour que l'écran montre ce qui sera
      // enregistré. Une image choisie par l'utilisateur n'est pas concernée.
      setState(() => _selectedImage = null);
    }
    final nameFromPreview = widget.initialNameFromPreview;
    if (nameFromPreview != null &&
        nameFromPreview.isNotEmpty &&
        nameFromPreview != oldWidget.initialNameFromPreview &&
        widget.nameController.text.trim().isEmpty) {
      widget.nameController.text = truncateWishName(nameFromPreview);
    }
    if (widget.previewLink != oldWidget.previewLink) {
      // Autre lien : le prix de l'ancien produit ne doit pas rester, même si
      // la nouvelle preview a le même montant ou n'en a pas.
      if (_isPreviewPriceUntouched) {
        _discardPreviewPrice();
      }
      // Même sans prix à retirer (vidé ou modifié), un montant identique sur
      // le nouveau lien doit pouvoir remplir le champ.
      _lastSeenPreviewPrice = null;
    }
    _applyPreviewPrice();
  }

  @override
  void dispose() {
    widget.priceController.removeListener(_onPriceChanged);
    _dummyFocusNode.dispose();
    super.dispose();
  }

  void _focusDummyNode() {
    _dummyFocusNode.requestFocus();
  }

  void enableAutovalidation() {
    if (_autovalidateMode != AutovalidateMode.onUserInteraction) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
    }
  }

  Future<void> _showImageOptions() async {
    final l10n = context.l10n;
    final existingUrl = widget.existingImageUrl;
    final hasImage = _selectedImage != null ||
        (!_hasRemovedExistingImage &&
            existingUrl != null &&
            existingUrl.isNotEmpty);

    await showImageOptionsBottomSheet(
      context,
      title: l10n.imageOptions,
      hasImage: hasImage,
      onPickFromGallery: _pickImageFromGallery,
      onTakePhoto: _takePhoto,
      onRemoveImage: _removeImage,
      removeImageTitle: l10n.removeImage,
      removeImageConfirmation: l10n.removeImageConfirmation,
    );
  }

  Future<void> _pickImageFromGallery() async {
    await _pickAndCropImage(ImageSource.gallery);
  }

  Future<void> _takePhoto() async {
    await _pickAndCropImage(ImageSource.camera);
  }

  Future<void> _pickAndCropImage(ImageSource source) async {
    try {
      final image = await AppImageCropper.pickAndCrop(
        context: context,
        source: source,
        mode: AppImageCropMode.wish,
        accentColor: widget.wishlistColor,
      );

      if (!mounted || image == null) {
        return;
      }

      setState(() {
        _selectedImage = image;
      });
      widget.onImageSelected(_selectedImage);
    } on PlatformException catch (e, stackTrace) {
      if (!mounted) {
        return;
      }

      if (_permissionDeniedCodes.contains(e.code)) {
        // The user refused the permission: expected, not worth a report
        showAppSnackBar(
          context,
          context.l10n.genericError,
          type: SnackBarType.error,
        );
        return;
      }
      showGenericError(context, error: e, stackTrace: stackTrace);
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _hasRemovedExistingImage = true;
    });
    widget.onImageSelected(null);
  }

  Future<void> _pickCurrency() async {
    final code = await showCurrencyPickerSheet(
      context,
      selected: widget.currency,
    );
    if (code != null && mounted) {
      // Le montant de la preview est dans sa devise : en changer sans toucher
      // au montant l'enregistrerait dans la mauvaise. Fait ici, avant que le
      // parent ne reformate le prix pour la nouvelle devise.
      if (code != widget.currency &&
          _isPreviewPriceUntouched &&
          code != _previewPriceCurrency) {
        _discardPreviewPrice();
      }
      widget.onCurrencyChanged(code);
    }
  }

  Future<void> _pasteLink(
    TextEditingController controller, {
    VoidCallback? onPasted,
  }) async {
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clipboardData?.text;
    if (text != null) {
      controller.text = cleanWishLink(text);
      onPasted?.call();
    }
  }

  Future<void> _openLink(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final uri = parseWebLink(controller.text);

    var isLaunched = false;
    if (uri != null) {
      try {
        isLaunched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        isLaunched = false;
      }
    }

    if (!isLaunched && context.mounted) {
      showAppSnackBar(
        context,
        context.l10n.linkNotValid,
        type: SnackBarType.error,
      );
    }
  }

  /// Paste and open buttons of a link field, on [color] (the field's fill
  /// differs inside the group gift card). The open button shows once the
  /// field holds a link.
  List<Widget> _linkButtons(
    BuildContext context,
    TextEditingController controller, {
    VoidCallback? onPasted,
    Color color = AppColors.background,
  }) {
    final l10n = context.l10n;
    Widget button({
      required IconData icon,
      required VoidCallback onPressed,
      required String tooltip,
    }) =>
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(24),
          ),
          child: IconButton(
            icon: Icon(icon, size: 20),
            onPressed: onPressed,
            tooltip: tooltip,
            color: AppColors.makara,
          ),
        );
    return [
      button(
        icon: Icons.content_paste,
        onPressed: () => _pasteLink(controller, onPasted: onPasted),
        tooltip: l10n.paste,
      ),
      // Nothing to open while the field is empty: the button would only say
      // the link is not valid, and it leaves room for the label.
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) => controller.text.trim().isEmpty
            ? const SizedBox.shrink()
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _smallGap,
                  button(
                    icon: Icons.open_in_new,
                    onPressed: () => _openLink(context, controller),
                    tooltip: l10n.openLink,
                  ),
                ],
              ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Form(
      key: widget.formKey,
      autovalidateMode: _autovalidateMode,
      child: Column(
        spacing: _columnSpacing,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _smallGap,
          AppTextField(
            controller: widget.nameController,
            label: l10n.wishNameLabel,
            icon: Icons.sell_outlined,
            validator: (value) => notNullValidator(value, l10n),
            textCapitalization: TextCapitalization.sentences,
            maxLength: wishNameMaxLength,
          ),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: widget.priceController,
                  label: l10n.wishPriceLabel,
                  icon: Icons.payments_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    DecimalTextInputFormatter(
                      maxDecimals: widget.maxPriceDecimals ??
                          currencyDecimalDigits(widget.currency),
                    ),
                  ],
                  suffixButtons: [
                    Consumer(
                      builder: (context, ref, _) => Tooltip(
                        message: l10n.currencyPickerChangeTooltip,
                        child: TextButton(
                          onPressed:
                              widget.isCurrencyLocked ? null : _pickCurrency,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            foregroundColor: AppColors.makara,
                          ),
                          child: Text(
                            Formatters.currencyLabel(
                              widget.currency,
                              viewerCurrencyCode:
                                  ref.watch(viewerCurrencyProvider),
                              locale:
                                  Localizations.localeOf(context).languageCode,
                            ),
                            style: AppTextStyles.small
                                .copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(12),
              Expanded(
                child: AppTextField(
                  controller: widget.quantityController,
                  label: l10n.wishQuantityLabel,
                  icon: Icons.one_x_mobiledata,
                  keyboardType: TextInputType.number,
                  // A group gift is one item
                  enabled: !widget.isGroupGift,
                ),
              ),
            ],
          ),
          if (widget.potUrlController case final potUrlController?)
            _GroupGiftBlock(
              isGroupGift: widget.isGroupGift,
              onChanged: widget.onGroupGiftChanged != null &&
                      (widget.isGroupGift || _hasPositivePrice)
                  ? widget.onGroupGiftChanged
                  : null,
              description: widget.groupGiftLockedReason ??
                  (widget.isGroupGift || _hasPositivePrice
                      ? l10n.groupGiftSwitchDescription
                      : l10n.groupGiftSwitchNeedsPrice),
              potUrlController: potUrlController,
              potUrlButtons: _linkButtons(
                context,
                potUrlController,
                color: AppColors.gainsboro,
              ),
            ),
          AppTextField(
            controller: widget.linkController,
            focusNode: widget.linkFocusNode,
            label: l10n.wishLinkLabel,
            icon: Icons.link,
            keyboardType: TextInputType.url,
            // maxLength cuts typing and a paste from the keyboard menu, like
            // the name field (accepted). A link set in code (share, deep
            // link, paste button) is not cut: the validator refuses it
            // before the database does.
            maxLength: wishLinkMaxLength,
            validator: (value) => validateWishLink(value, l10n),
            suffixButtons: _linkButtons(
              context,
              widget.linkController,
              onPasted: widget.onLinkPasted,
            ),
          ),
          AppTextField(
            controller: widget.descriptionController,
            label: l10n.wishDescriptionLabel,
            icon: Icons.description_outlined,
            maxLines: 4,
            minLines: 4,
            textCapitalization: TextCapitalization.sentences,
          ),
          ImageUploadField(
            imageFile: _selectedImage,
            existingImageUrl:
                _hasRemovedExistingImage ? null : widget.existingImageUrl,
            isPreviewLoading: widget.isPreviewImageLoading,
            onTap: () {
              _showImageOptions();
              _focusDummyNode();
            },
          ),
          Focus(
            focusNode: _dummyFocusNode,
            child: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// The group gift switch, and the pot link it reveals.
class _GroupGiftBlock extends StatelessWidget {
  const _GroupGiftBlock({
    required this.isGroupGift,
    required this.onChanged,
    required this.description,
    required this.potUrlController,
    required this.potUrlButtons,
  });

  static const _revealDuration = Duration(milliseconds: 250);

  final bool isGroupGift;
  final ValueChanged<bool>? onChanged;
  final String description;
  final TextEditingController potUrlController;

  /// Paste and open, as for the wish link.
  final List<Widget> potUrlButtons;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onChanged = this.onChanged;
    // The pot link belongs to the switch: it shows inside the same card
    final revealed = isGroupGift
        ? Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: AppTextField(
              key: const ValueKey('pot-url-field'),
              controller: potUrlController,
              label: l10n.groupGiftPotUrlLabel,
              icon: Icons.link,
              keyboardType: TextInputType.url,
              maxLength: wishLinkMaxLength,
              validator: (value) => validateWishLink(value, l10n),
              backgroundColor: AppColors.background,
              suffixButtons: potUrlButtons,
            ),
          )
        : const SizedBox(width: double.infinity);

    return Material(
      color: AppColors.gainsboro,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: InkWell(
              onTap: onChanged == null ? null : () => onChanged(!isGroupGift),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  children: [
                    const Icon(groupGiftIcon, color: AppColors.makara),
                    const Gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.groupGiftLabel,
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.darkGrey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            description,
                            style: AppTextStyles.smaller.copyWith(
                              color: AppColors.makara,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(8),
                    AppSwitch(
                      value: isGroupGift,
                      activeIcon: groupGiftIcon,
                      inactiveIcon: Icons.card_giftcard,
                      onChanged: onChanged,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // The link keeps its text while hidden: its controller is the
          // screen's. No AnimatedSize when animations are reduced: with a
          // zero duration it relayouts itself during its own layout.
          if (MediaQuery.disableAnimationsOf(context))
            revealed
          else
            AnimatedSize(
              duration: _revealDuration,
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: revealed,
            ),
        ],
      ),
    );
  }
}
