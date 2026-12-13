// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Wishy';

  @override
  String get emailField => 'Email';

  @override
  String get validEmailError => 'Veuillez saisir une adresse e-mail valide';

  @override
  String get passwordField => 'Mot de passe';

  @override
  String get passwordRequirementMinLength => 'Au moins 8 caractères';

  @override
  String get passwordRequirementUppercase => 'Au moins une majuscule';

  @override
  String get passwordRequirementLowercase => 'Au moins une minuscule';

  @override
  String get passwordRequirementNumber => 'Au moins un chiffre';

  @override
  String get passwordRequirementSpecialChar =>
      'Au moins un caractère spécial (- _ ! ? @, etc.)';

  @override
  String get passwordSecurityError =>
      'Le mot de passe ne respecte pas tous les critères de sécurité';

  @override
  String get signIn => 'Se connecter';

  @override
  String get signUp => 'S\'inscrire';

  @override
  String get dontHaveAccount => 'Vous n\'avez pas de compte ?\nCréez-en un !';

  @override
  String get haveAccount => 'Vous avez déjà un compte ?\nConnectez-vous !';

  @override
  String get socialSignInSeparator => 'ou';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get continueWithApple => 'Continuer avec Apple';

  @override
  String get googleSignInSafariUnavailable =>
      'La connexion Google a besoin de Safari. Utilisez votre email ou Apple.';

  @override
  String get googleSignInNoAccount =>
      'Connexion Google impossible. Ajoutez un compte Google au téléphone, ou utilisez votre email.';

  @override
  String get invalidLoginCredentials => 'Identifiants de connexion invalides';

  @override
  String get userAlreadyRegistered => 'Cet email est déjà enregistré';

  @override
  String get emailNotConfirmed =>
      'Votre email n\'est pas encore confirmé. Ouvrez le lien reçu par email, puis reconnectez-vous.';

  @override
  String get genericError => 'Une erreur est survenue, veuillez réessayer.';

  @override
  String get inputTooLong => 'La saisie est trop longue.';

  @override
  String get wishReceivedByOthers =>
      'D\'autres personnes ont aussi reçu ce wish : il reste dans tes reçus.';

  @override
  String get wishOverbooked =>
      'Ce wish vient d\'être réservé par quelqu\'un d\'autre. Actualise et réessaie.';

  @override
  String get wishQuantityBelowBooked =>
      'Impossible de baisser la quantité : une partie de ce wish est déjà réservée.';

  @override
  String get networkError =>
      'Problème de connexion. Vérifie ton réseau puis réessaie.';

  @override
  String get networkErrorTitle => 'Problème de connexion';

  @override
  String get networkErrorDescription =>
      'Ta connexion internet semble absente ou trop lente. Vérifie ton Wi-Fi ou tes données mobiles, puis réessaie.';

  @override
  String get loadingErrorTitle => 'Impossible de charger cette page';

  @override
  String get loadingErrorDescription =>
      'Le problème vient sûrement de chez nous. Réessaie dans quelques instants.';

  @override
  String get retryButton => 'Réessayer';

  @override
  String get updateRequiredTitle => 'Mise à jour requise';

  @override
  String get updateRequiredDescription =>
      'Cette version de Wishy n\'est plus prise en charge. Mets l\'application à jour pour continuer.';

  @override
  String get updateRequiredNoLinkIosDescription =>
      'Cette version de Wishy n\'est plus prise en charge. Mets l\'application à jour depuis TestFlight pour continuer.';

  @override
  String get updateRequiredNoLinkAndroidDescription =>
      'Cette version de Wishy n\'est plus prise en charge. Mets l\'application à jour depuis le Play Store pour continuer.';

  @override
  String get updateAvailableTitle => 'Nouvelle version disponible';

  @override
  String get updateAvailableMessage =>
      'Mets Wishy à jour pour profiter des dernières nouveautés.';

  @override
  String get updateAvailableNoLinkIosMessage =>
      'Mets Wishy à jour depuis TestFlight pour profiter des dernières nouveautés.';

  @override
  String get updateAvailableNoLinkAndroidMessage =>
      'Mets Wishy à jour depuis le Play Store pour profiter des dernières nouveautés.';

  @override
  String get updateButton => 'Mettre à jour';

  @override
  String get updateLaterButton => 'Plus tard';

  @override
  String get updateReadyMessage => 'Mise à jour prête';

  @override
  String get updateRestartButton => 'Redémarrer';

  @override
  String get updateDownloadFailedMessage =>
      'Le téléchargement de la mise à jour a échoué';

  @override
  String get updateOpenStoreButton => 'Ouvrir le Play Store';

  @override
  String get pseudoField => 'Pseudo';

  @override
  String get validPseudoError => 'Le pseudo ne peut pas être vide';

  @override
  String get pseudoAlreadyExists => 'Ce pseudo est déjà utilisé';

  @override
  String get savePseudo => 'Enregistrer';

  @override
  String get pseudoStepTitle => 'Choisis ton pseudo';

  @override
  String get pseudoStepExplanation =>
      'C\'est le nom que tes amis verront dans Wishy.';

  @override
  String get pseudoStepSignOut => 'Se déconnecter';

  @override
  String get bookedWishesScreenTitle => 'Réservations';

  @override
  String get bookedWishesEmptyTitle => 'Aucune réservation';

  @override
  String get bookedWishesEmptyCallToAction =>
      'Explorer les wishlists de vos amis';

  @override
  String get settingsScreenTitle => 'Paramètres';

  @override
  String get settingsScreenEmail => 'Email';

  @override
  String get settingsScreenEmailModify => 'Modifier';

  @override
  String get settingsScreenDisconnect => 'Se déconnecter';

  @override
  String get settingsScreenDisconnectDialogTitle => 'Se déconnecter';

  @override
  String get settingsScreenDisconnectDialogExplanation =>
      'Es-tu sûr de vouloir te déconnecter ?';

  @override
  String get settingsScreenPasswordModify => 'Modifier mon mot de passe';

  @override
  String get changePasswordScreenTitle => 'Mot de passe';

  @override
  String get oldPasswordField => 'Ancien mot de passe';

  @override
  String get newPasswordField => 'Nouveau mot de passe';

  @override
  String get confirmNewPasswordField => 'Confirmer le nouveau mot de passe';

  @override
  String get passwordsDoNotMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get oldPasswordIncorrect => 'Ancien mot de passe incorrect.';

  @override
  String get changePasswordConfirm => 'Modifier';

  @override
  String get newPasswordShouldBeDifferent =>
      'Le nouveau mot de passe doit être différent de l\'ancien.';

  @override
  String get passwordTooWeak =>
      'Le mot de passe est trop faible, choisissez-en un autre.';

  @override
  String get reauthenticationNeeded =>
      'Votre session a expiré, veuillez recommencer.';

  @override
  String get changePseudoScreenTitle => 'Pseudo';

  @override
  String get newPseudoField => 'Nouveau pseudo';

  @override
  String get changePseudoConfirm => 'Modifier';

  @override
  String get changePseudoSuccess => 'Pseudo modifié avec succès !';

  @override
  String get editProfileScreenTitle => 'Modifier le profil';

  @override
  String get editProfilePseudo => 'Pseudo';

  @override
  String get editProfileBirthday => 'Anniversaire';

  @override
  String get editProfileBirthdayNotSet => 'Non renseigné';

  @override
  String get editProfileFriendName => 'Nom privé';

  @override
  String get editProfileFriendNameNotSet => 'Non renseigné';

  @override
  String get editProfilePrivacy =>
      'Seuls tes amis voient ton anniversaire et ton nom privé. Ton pseudo et ta photo sont visibles par tous.';

  @override
  String get changeBirthdayScreenTitle => 'Anniversaire';

  @override
  String get changeBirthdayExplanation => 'Seuls tes amis le verront.';

  @override
  String get changeBirthdayConfirm => 'Enregistrer';

  @override
  String get changeBirthdayRemove => 'Supprimer mon anniversaire';

  @override
  String get changeBirthdaySuccess => 'Anniversaire enregistré !';

  @override
  String get changeBirthdayRemoved => 'Anniversaire supprimé !';

  @override
  String get changeFriendNameScreenTitle => 'Nom privé';

  @override
  String get changeFriendNameExplanation =>
      'Seuls tes amis te verront sous ce nom, à la place de ton pseudo.';

  @override
  String get friendNameField => 'Nom privé';

  @override
  String get friendNameRequired => 'Écris le nom que tes amis verront';

  @override
  String get friendNameInvalid =>
      'Ce nom n\'est pas valide : vérifie sa longueur et ses caractères';

  @override
  String get friendNameTooLong => 'Ce nom est trop long';

  @override
  String get changeFriendNameConfirm => 'Enregistrer';

  @override
  String get changeFriendNameRemove => 'Supprimer ce nom';

  @override
  String get changeFriendNameSuccess => 'Nom privé enregistré !';

  @override
  String get changeFriendNameRemoved =>
      'Nom supprimé : tes amis verront ton pseudo';

  @override
  String get birthdayStepTitle => 'C\'est quand ton anniversaire ?';

  @override
  String get birthdayStepExplanation => 'Seuls tes amis le verront.';

  @override
  String get birthdayStepLater => 'Plus tard';

  @override
  String friendBirthdayBadge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'dans $days j',
      one: 'demain',
      zero: 'aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String friendBirthdayWithCountdown(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'dans $days jours',
      one: 'demain',
      zero: 'aujourd\'hui !',
    );
    return '$date · $_temp0';
  }

  @override
  String friendDetailsBirthdayLine(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'dans $days j',
      one: 'demain',
      zero: 'aujourd\'hui !',
    );
    return '$date · $_temp0';
  }

  @override
  String get changePasswordSuccess => 'Mot de passe changé avec succès !';

  @override
  String get settingsScreenDeleteAccount => 'Supprimer mon compte';

  @override
  String get settingsScreenDeleteAccountDialogTitle => 'Supprimer mon compte';

  @override
  String get settingsScreenDeleteAccountDialogExplanation =>
      'Es-tu sûr de vouloir supprimer ton compte ? Cette action est irréversible et toutes tes données seront définitivement supprimées.';

  @override
  String get deleteAccountSuccess => 'Compte supprimé avec succès !';

  @override
  String get confirmDialogConfirmButtonLabel => 'OK';

  @override
  String get noWishlist => 'Aucune wishlist';

  @override
  String get createButton => 'Créer';

  @override
  String get createWishlist => 'Créer une wishlist';

  @override
  String get name => 'Nom';

  @override
  String get cancelButton => 'Annuler';

  @override
  String get closeDialog => 'Fermer la fenêtre contextuelle';

  @override
  String get fiendsScreenTitle => 'Amis';

  @override
  String get noFriend => 'Aucun ami';

  @override
  String get addButton => 'Ajouter';

  @override
  String get emailOrPseudoHint => 'Email ou pseudo';

  @override
  String get noUserFound => 'Aucun utilisateur trouvé';

  @override
  String get friendDetailsRemove => 'Supprimer';

  @override
  String get removeFriendConfirmation =>
      'Es-tu sûr de vouloir supprimer cet ami ?';

  @override
  String get removeFriendSuccess => 'Ami supprimé avec succès !';

  @override
  String numberOfWishlists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishlists',
      one: '1 wishlist',
      zero: '0 wishlist',
    );
    return '$_temp0';
  }

  @override
  String numberOfWishs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs',
      one: '1 wish',
      zero: '0 wish',
    );
    return '$_temp0';
  }

  @override
  String get friendDetailsMutualFriendsTitle => 'Amis en commun';

  @override
  String get friendDetailsNoMutualFriends => 'Aucun ami en commun';

  @override
  String get seeAll => 'Voir plus';

  @override
  String get hide => 'Masquer';

  @override
  String get friendDetailsWishlistsTitle => 'Wishlists publiques';

  @override
  String get wishlistsScreenTitle => 'Wishlists';

  @override
  String get wishlistStatusPending => 'En attente';

  @override
  String get wishlistStatusBooked => 'Réservés';

  @override
  String get wishlistSearchHint => 'Rechercher un wish...';

  @override
  String get bookedWishesSearchHint => 'Par wish ou pseudo...';

  @override
  String get wishlistNoWish => 'Aucun wish';

  @override
  String get wishlistNoWishBooked => 'Aucun wish réservé';

  @override
  String get wishlistNoWishBookedDisplayed =>
      'Tu as choisi de ne pas afficher les wishs réservés';

  @override
  String get wishlistAddWish => 'Ajouter un wish';

  @override
  String get createWishBottomSheetTitle => 'Créer un wish';

  @override
  String get createWishSuccess => 'Wish créé avec succès !';

  @override
  String get editWishBottomSheetTitle => 'Modifier un wish';

  @override
  String get deleteWish => 'Supprimer le wish';

  @override
  String get deleteWishConfirmationMessage =>
      'Es-tu sûr de vouloir supprimer ce wish ?';

  @override
  String get deleteWishSuccess => 'Wish supprimé avec succès !';

  @override
  String get editButton => 'Modifier';

  @override
  String get wishNameLabel => 'Nom';

  @override
  String get settingsCurrency => 'Devise';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get settingsLanguagePhone => 'Langue du téléphone';

  @override
  String get languagePickerTitle => 'Langue de l\'app';

  @override
  String get currencyPickerTitle => 'Devise';

  @override
  String get currencyPickerSearchHint => 'Rechercher une devise';

  @override
  String get currencyPickerAllCurrencies => 'Toutes les devises';

  @override
  String get currencyPickerChangeTooltip => 'Changer de devise';

  @override
  String get wishPriceLabel => 'Prix';

  @override
  String get wishQuantityLabel => 'Quantité';

  @override
  String get wishLinkLabel => 'Lien';

  @override
  String get wishDescriptionLabel => 'Description';

  @override
  String get wishImageLabel => 'Image du wish';

  @override
  String get uploadImage => 'Ajouter une image';

  @override
  String get wishNameError => 'Le nom du wish est requis';

  @override
  String get notNullError => 'Ce champ est requis';

  @override
  String get invalidNumber => 'Nombre invalide';

  @override
  String numberRangeError(Object max, Object min) {
    return 'Saisis un nombre entre $min et $max';
  }

  @override
  String get openLink => 'Ouvrir le lien';

  @override
  String get paste => 'Coller';

  @override
  String get linkNotValid => 'Le lien n\'est pas valide !';

  @override
  String get wishLinkTooLong => 'Le lien est trop long (2048 caractères max).';

  @override
  String get iWantToGiveIt => 'Je veux l\'offrir';

  @override
  String get addToFavourites => 'Ajouter aux favoris';

  @override
  String get removeFromFavourites => 'Retirer des favoris';

  @override
  String get cancelBooking => 'Annuler ma réservation';

  @override
  String get modifyBooking => 'Modifier ma réservation';

  @override
  String get modifyCompletedQuantity => 'Modifier la quantité complétée';

  @override
  String get completedWishOptions => 'Options du wish';

  @override
  String get modifyCompletionDate => 'Modifier la date de complétion';

  @override
  String get cancelBookingDialogTitle => 'Annuler la réservation';

  @override
  String get cancelBookingDialogExplanation =>
      'Es-tu sûr de vouloir annuler cette réservation ?';

  @override
  String get noDescription => 'Aucune description';

  @override
  String get save => 'Enregistrer';

  @override
  String get updateSuccess => 'Mise à jour effectuée avec succès !';

  @override
  String get deleteWishlist => 'Supprimer ma wishlist';

  @override
  String get deleteWishlistConfirmation =>
      'Es-tu sûr de vouloir supprimer cette wishlist ?';

  @override
  String get deleteWishlistWishesWarning =>
      'Les wishs non complétés seront supprimés. Les wishs complétés resteront dans ton historique.';

  @override
  String get deleteWishlistSuccess => 'Wishlist supprimée avec succès !';

  @override
  String get leaveWishlist => 'Quitter la wishlist';

  @override
  String get leaveWishlistConfirmation =>
      'Tu ne feras plus partie de cette wishlist, sauf si on t\'y invite à nouveau. Les wishs que tu as ajoutés y restent, et tu gardes ceux que tu as reçus.';

  @override
  String get leaveWishlistSuccess => 'Tu as quitté la wishlist';

  @override
  String get deleteCollaborativeWishlistWarning =>
      'Elle sera aussi supprimée pour les autres membres.';

  @override
  String get collaborativeWishlistOwnerSettings =>
      'La visibilité et les réservations sont réglées par le propriétaire de la wishlist.';

  @override
  String get receivedOnCollaborativeWishlist =>
      'Reçu sur une wishlist collaborative';

  @override
  String get wishlistMembers => 'Membres';

  @override
  String cancelInvitationConfirmation(String pseudo) {
    return '$pseudo ne recevra plus cette invitation.';
  }

  @override
  String get wishlistPrivateCollaborativeDescription =>
      'Seuls ses membres la voient. Le partage par lien est désactivé.';

  @override
  String get seeBookedWishesAllMembersNote =>
      'Ce réglage vaut pour tous les membres.';

  @override
  String sharedWishlistCreated(String pseudo) {
    return 'Wishlist créée, invitation envoyée à $pseudo';
  }

  @override
  String get sharedWishlistInviteFailed =>
      'Wishlist créée, mais l\'invitation n\'est pas partie. Tu peux inviter depuis ses paramètres.';

  @override
  String get friendsLoadError => 'Impossible de charger tes amis.';

  @override
  String get wishlistOwnerRole => 'Propriétaire';

  @override
  String get invitationPending => 'Invitation envoyée';

  @override
  String get inviteFriends => 'Inviter des amis';

  @override
  String get inviteButton => 'Inviter';

  @override
  String get noFriendToInvite => 'Tous tes amis sont déjà membres ou invités.';

  @override
  String get inviteFriendsSuccess => 'Invitations envoyées';

  @override
  String get removeMember => 'Retirer de la wishlist';

  @override
  String removeMemberConfirmation(String pseudo) {
    return '$pseudo ne verra plus cette wishlist. Les wishs ajoutés par $pseudo y restent.';
  }

  @override
  String get cancelInvitation => 'Annuler l\'invitation';

  @override
  String get homeCardPushOverline => 'Notifications';

  @override
  String get homeCardPushTitle => 'Active les notifs pour ne rien rater';

  @override
  String homeCardPushTitleFriend(String pseudo) {
    return 'Active les notifs pour ne pas rater l\'anniversaire de $pseudo';
  }

  @override
  String get homeCardPushAction => 'Activer';

  @override
  String get homeCardInvitationOverline => 'Wishlist collaborative';

  @override
  String wishlistInvitationMessage(String ownerPseudo, String wishlistName) {
    return '$ownerPseudo t\'invite à rejoindre la wishlist « $wishlistName »';
  }

  @override
  String get acceptInvitation => 'Rejoindre';

  @override
  String get declineInvitation => 'Refuser';

  @override
  String get invitationNoLongerValid => 'Cette invitation n\'est plus valable';

  @override
  String get invitationAccepted => 'Tu as rejoint la wishlist';

  @override
  String get createSharedWishlist => 'Créer une wishlist collaborative';

  @override
  String createSharedWishlistTitle(String pseudo) {
    return 'Wishlist collaborative avec $pseudo';
  }

  @override
  String wishAddedBy(String pseudo) {
    return 'Ajouté par $pseudo';
  }

  @override
  String get collaborativeWishlistLabel => 'Wishlist collaborative';

  @override
  String get wishlistDeleted => 'Cette wishlist a été supprimée';

  @override
  String get wishlistNoLongerAvailable =>
      'Cette wishlist n\'est plus disponible';

  @override
  String get wishUnavailable => 'Ce wish n\'est plus disponible';

  @override
  String get sortWishs => 'Trier les wishs';

  @override
  String get sortByFavorite => 'Par favoris';

  @override
  String get sortByAlphabetical => 'Par ordre alphabétique';

  @override
  String get sortByPrice => 'Par prix';

  @override
  String get sortByDate => 'Par date de création';

  @override
  String get sortByCompletedAt => 'Par date de complétion';

  @override
  String get sortByBookingCount => 'Par nombre de réservations';

  @override
  String get selectQuantityToGive => 'Quelle quantité souhaites-tu offrir ?';

  @override
  String get selectQuantityToComplete => 'Quelle quantité as-tu complétée ?';

  @override
  String get wishReservedSuccess => 'Wish réservé avec succès !';

  @override
  String quantityCannotBeLowerThanBooked(Object bookedQuantity) {
    return 'La quantité ne peut pas être inférieure à $bookedQuantity (quantité déjà réservée)';
  }

  @override
  String get deleteSelectedWishes => 'Supprimer les wishs';

  @override
  String get deleteSelectedWishConfirmation =>
      'Voulez-vous vraiment supprimer ce wish ?';

  @override
  String deleteSelectedWishesConfirmation(int count) {
    return 'Voulez-vous vraiment supprimer ces $count wishs ?';
  }

  @override
  String wishesDeleted(int count) {
    return '$count wishs supprimés avec succès !';
  }

  @override
  String get moveWishes => 'Déplacer des wishs';

  @override
  String get moveButton => 'Déplacer';

  @override
  String get reintegrateWish => 'Réintégrer un wish';

  @override
  String get reintegrateWishExplanation =>
      'La wishlist d\'origine de ce wish a été supprimée, sélectionne la wishlist vers laquelle tu veux le réintégrer :';

  @override
  String get reintegrateButton => 'Réintégrer';

  @override
  String get selectWishlist => 'Sélectionner une wishlist';

  @override
  String selectDestinationWishlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ces $count wishs',
      one: 'ce wish',
    );
    return 'Sélectionne la wishlist vers laquelle tu veux déplacer $_temp0 :';
  }

  @override
  String get noOtherWishlistsAvailable => 'Aucune autre wishlist disponible';

  @override
  String get addToMyWishes => 'Ajouter à mes wishs';

  @override
  String get duplicateWish => 'Dupliquer le wish';

  @override
  String get copyWishDescription =>
      'Sélectionne la wishlist dans laquelle tu veux ajouter ce wish. Tu pourras le modifier avant de l\'enregistrer.';

  @override
  String get noWishlistToCopyTo =>
      'Tu n\'as aucune wishlist où ajouter ce wish';

  @override
  String wishCopiedTo(String wishlist) {
    return 'Wish ajouté à $wishlist !';
  }

  @override
  String get closeButton => 'Fermer';

  @override
  String get errorLoadingWishlists => 'Erreur lors du chargement des wishlists';

  @override
  String wishesMoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs déplacés avec succès !',
      one: 'Wish déplacé avec succès !',
    );
    return '$_temp0';
  }

  @override
  String get avatarOptions => 'Modification de l\'avatar';

  @override
  String get chooseFromGallery => 'Choisir depuis la galerie';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get imageOptions => 'Ajout de l\'image';

  @override
  String get cropImageTitle => 'Recadrer l\'image';

  @override
  String get cropImageCancel => 'Annuler';

  @override
  String get cropImageValidate => 'Valider';

  @override
  String get removeImage => 'Supprimer l\'image';

  @override
  String get removeImageConfirmation =>
      'Es-tu sûr de vouloir supprimer cette image ?';

  @override
  String get avatarLoadError => 'Erreur lors du chargement de l\'image';

  @override
  String get forgotPasswordButton => 'Mot de passe oublié ?';

  @override
  String get forgotPasswordTitle => 'Mot de passe oublié';

  @override
  String get forgotPasswordDescription =>
      'Veuillez saisir votre adresse e-mail afin de recevoir le lien de réinitialisation de votre mot de passe.';

  @override
  String get forgotPasswordSendButton => 'Envoyer';

  @override
  String get forgotPasswordEmailSent =>
      'Un e-mail de réinitialisation a été envoyé !';

  @override
  String get resetPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get resetPasswordDescription =>
      'Saisissez votre nouveau mot de passe.';

  @override
  String get resetPasswordConfirm => 'Réinitialiser';

  @override
  String get resetPasswordSuccess =>
      'Mot de passe réinitialisé avec succès ! Reconnectez-vous avec votre nouveau mot de passe.';

  @override
  String get resetPasswordLinkExpired =>
      'Le lien de réinitialisation a expiré. Veuillez en demander un nouveau.';

  @override
  String get settingsSignedInAs => 'Connecté en tant que';

  @override
  String get settingsGeneral => 'Général';

  @override
  String get settingsAbout => 'À propos';

  @override
  String get settingsTermsOfUse => 'Conditions d\'utilisation';

  @override
  String get settingsPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get settingsPrivacy => 'Confidentialité';

  @override
  String get settingsCrashReports => 'Envoyer les rapports de plantage';

  @override
  String get settingsCrashReportsDescription =>
      'En cas de plantage ou d\'erreur, des infos techniques nous sont envoyées pour qu\'on puisse corriger le problème.';

  @override
  String get completedWishesScreenTitle => 'Wishs complétés';

  @override
  String get completedWishesEmptyTitle => 'Aucun wish complété';

  @override
  String get markWishAsCompleted => 'Marquer comme complété';

  @override
  String get unmarkWishAsCompleted => 'Retirer des complétés';

  @override
  String get unmarkWishConfirmTitle => 'Retirer des wishs complétés';

  @override
  String unmarkWishConfirmMessage(String wishlistName) {
    return 'Ce wish redeviendra visible dans la wishlist \"$wishlistName\".';
  }

  @override
  String get unmarkWishArchivedConfirmMessage =>
      'Choisis une wishlist dans laquelle remettre ce wish.';

  @override
  String get deletedWishlist => 'Wishlist supprimée';

  @override
  String get friendCompletedWishesTitle => 'Wishs complétés';

  @override
  String get seeAllCompletedWishes => 'Tout voir';

  @override
  String completionDateDialogTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quand les as-tu reçus ?',
      one: 'Quand l\'as-tu reçu ?',
    );
    return '$_temp0';
  }

  @override
  String completionDateDialogExplanation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sélectionne la date à laquelle ces $count wishs t\'ont été offerts.',
      one: 'Sélectionne la date à laquelle ce wish t\'a été offert.',
    );
    return '$_temp0';
  }

  @override
  String get completeButton => 'Compléter';

  @override
  String get continueButton => 'Continuer';

  @override
  String wishesCompletedSnackBar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajoutés à tes wishs complétés !',
      one: 'Ajouté à tes wishs complétés !',
    );
    return '$_temp0';
  }

  @override
  String get snackBarSeeAction => 'Voir';

  @override
  String get relativeDateToday => 'Aujourd\'hui';

  @override
  String get relativeDateYesterday => 'Hier';

  @override
  String relativeDateDaysAgo(int count) {
    return 'Il y a $count jours';
  }

  @override
  String relativeDateWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count semaines',
      one: 'Il y a 1 semaine',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesTabToGive => 'À offrir';

  @override
  String get bookedWishesTabGiven => 'Offerts';

  @override
  String bookedWishesToGiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à offrir',
      one: '1 à offrir',
      zero: '0 à offrir',
    );
    return '$_temp0';
  }

  @override
  String bookedWishesGivenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offerts',
      one: '1 offert',
      zero: '0 offert',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesNothingToGive =>
      'Plus rien à offrir : tout a été reçu';

  @override
  String get bookedWishesNothingGiven =>
      'Les wishs réservés que tes amis ont reçus apparaîtront ici';

  @override
  String bookedWishReceivedOn(String date) {
    return 'Reçu le $date';
  }

  @override
  String wishlistSelectionCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sélectionnés',
      one: 'sélectionné',
      zero: 'sélectionné',
    );
    return '$_temp0';
  }

  @override
  String wishlistSelectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '1 sélectionné',
      zero: '0 sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get wishlistSelectAll => 'Tout sélectionner';

  @override
  String get wishlistExitSelection => 'Quitter la sélection';

  @override
  String get wishlistSelectionComplete => 'Compléter';

  @override
  String get wishlistSelectionMove => 'Déplacer';

  @override
  String get wishlistSelectionDelete => 'Supprimer';

  @override
  String get wishlistSettingsTitle => 'Paramètres';

  @override
  String get wishlistNameLabel => 'Nom de la wishlist';

  @override
  String get wishlistNameRequired => 'Donne un nom à ta wishlist';

  @override
  String get wishlistColorLabel => 'Couleur';

  @override
  String get colorBlue => 'Bleu';

  @override
  String get colorPurple => 'Violet';

  @override
  String get colorYellow => 'Jaune';

  @override
  String get colorGreen => 'Vert';

  @override
  String get colorChristmas => 'Noël';

  @override
  String get publicWishlistLabel => 'Wishlist publique';

  @override
  String get wishlistPublicDescription =>
      'Tes proches peuvent la voir et tu peux la partager par lien.';

  @override
  String get wishlistPrivateDescription =>
      'Toi seul la vois. Le partage par lien est désactivé.';

  @override
  String get seeBookedWishesLabel => 'Voir ce qui est réservé';

  @override
  String get seeBookedWishesOnDescription =>
      'Tu vois quels wishs ont été réservés. Adieu la surprise !';

  @override
  String get seeBookedWishesOffDescription =>
      'Tu ne sais pas ce qui a été réservé : la surprise reste entière.';

  @override
  String get deleteButton => 'Supprimer';

  @override
  String get unsavedChangesTitle => 'Quitter sans enregistrer ?';

  @override
  String get unsavedChangesMessage => 'Tes modifications seront perdues.';

  @override
  String get unsavedChangesLeave => 'Quitter sans enregistrer';

  @override
  String get unsavedChangesKeepEditing => 'Continuer à modifier';

  @override
  String get wishlistSettingsMembersOnly =>
      'Seuls les membres de cette wishlist peuvent modifier ses paramètres';

  @override
  String get homeMyWishlists => 'Mes wishlists';

  @override
  String get homeNoWishlist => 'Pas encore de wishlist';

  @override
  String homeReceivedWishes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs reçus',
      one: '1 wish reçu',
    );
    return '$_temp0';
  }

  @override
  String get homeCardHide => 'Masquer';

  @override
  String get homeCardLater => 'Plus tard';

  @override
  String get homeCardHidden => 'Carte masquée';

  @override
  String homeCardPostponed(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Reportée de $days jours',
      one: 'Reportée à demain',
    );
    return '$_temp0';
  }

  @override
  String get homeCardFriendBirthdayTodayOverline => 'C\'est aujourd\'hui !';

  @override
  String homeCardFriendBirthdayTodayTitle(String pseudo) {
    return 'Joyeux anniversaire à $pseudo';
  }

  @override
  String get homeCardSeeTheirList => 'Voir sa liste';

  @override
  String homeCardFriendBirthdaySoonTitle(String pseudo) {
    return 'Anniversaire de $pseudo';
  }

  @override
  String get homeCardSeeTheirWishlists => 'Voir ses wishlists';

  @override
  String homeCardAfterPartyBirthdayOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ton anniversaire, c\'était il y a $days jours',
      one: 'Ton anniversaire, c\'était hier',
    );
    return '$_temp0';
  }

  @override
  String homeCardAfterPartyChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noël, c\'était il y a $days jours',
      one: 'Noël, c\'était hier',
    );
    return '$_temp0';
  }

  @override
  String get homeCardAfterPartyChristmasTitle => 'Le Père Noël est passé ?';

  @override
  String get homeCardAfterPartyBirthdayTitle => 'Tu as été gâté ?';

  @override
  String get homeCardAfterPartyAction => 'Cocher ce que j\'ai reçu';

  @override
  String get homeCardAfterPartyNoList =>
      'Ouvre la bonne liste ci-dessous pour cocher ce que tu as reçu.';

  @override
  String homeCardBookedReminderBirthdayOverline(String pseudo, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'dans $days jours',
      one: 'demain',
      zero: 'aujourd\'hui',
    );
    return 'Rappel · $pseudo fête son anniversaire $_temp0';
  }

  @override
  String homeCardBookedReminderChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noël dans $days jours',
      one: 'Noël demain',
      zero: 'c\'est Noël aujourd\'hui',
    );
    return 'Rappel · $_temp0';
  }

  @override
  String homeCardBookedReminderTitle(String wish) {
    return 'Tu as réservé $wish';
  }

  @override
  String get homeCardSeeTheWish => 'Voir le wish';

  @override
  String homeCardRemovedOverline(String pseudo) {
    return 'Changement chez $pseudo';
  }

  @override
  String get homeCardRemovedOverlineNoPseudo => 'Changement dans une wishlist';

  @override
  String homeCardRemovedTitle(String pseudo, String wish) {
    return '$pseudo a retiré $wish que tu avais réservé';
  }

  @override
  String get homeCardRemovedTitleNoPseudo =>
      'Un wish que tu avais réservé a été retiré';

  @override
  String get homeCardRemovedBody =>
      'Si tu l\'as déjà acheté, tu peux toujours l\'offrir. Sinon, sa liste a d\'autres idées.';

  @override
  String get homeCardRemovedBodyNoList =>
      'Si tu l\'as déjà acheté, tu peux toujours l\'offrir.';

  @override
  String homeCardAcceptedTitle(String pseudo) {
    return '$pseudo a accepté ta demande';
  }

  @override
  String homeCardChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noël dans $days jours',
      one: 'Noël demain',
      zero: 'C\'est le grand jour',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ta liste « $name » a $count wishs',
      one: 'Ta liste « $name » a 1 wish',
      zero: 'Ta liste « $name » est vide',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitleNoCount(String name) {
    return 'Ta liste « $name »';
  }

  @override
  String get homeCardChristmasListAction => 'Compléter';

  @override
  String get homeCardChristmasNoListTitle => 'Noël approche';

  @override
  String get homeCardChristmasNoListAction => 'Créer ma liste de Noël';

  @override
  String get homeCardChristmasDayTitle => 'Le Père Noël a lu ta liste ?';

  @override
  String get homeCardChristmasDayAction => 'Voir ma liste';

  @override
  String homeCardOnboardingStep(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String get homeCardOnboardingWishlistTitle => 'Crée ta première wishlist';

  @override
  String get homeCardOnboardingWishlistAction => 'Créer une wishlist';

  @override
  String get homeCardOnboardingFriendTitle => 'Ajoute un ami';

  @override
  String get homeCardOnboardingFriendAction => 'Ajouter un ami';

  @override
  String get homeCardOnboardingBirthdayTitle => 'Ajoute ton anniversaire';

  @override
  String get homeCardOnboardingBirthdayAction => 'Ajouter';

  @override
  String get homeCardOnboardingPhotoTitle => 'Mets une photo';

  @override
  String get homeCardOnboardingPhotoAction => 'Choisir une photo';

  @override
  String homeCardStaleOverline(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '1 mois',
      zero: '0 mois',
    );
    return 'Pas touchée depuis $_temp0';
  }

  @override
  String homeCardStaleTitle(String name) {
    return '« $name » est toujours à jour ?';
  }

  @override
  String get homeCardStaleConfirm => 'Oui, c\'est bon';

  @override
  String get homeCardStaleReview => 'La revoir';

  @override
  String homeCardYearRecapOverline(String year) {
    return 'Ton année Wishy $year';
  }

  @override
  String homeCardYearRecapTitle(String received, String offered) {
    return '$received, $offered';
  }

  @override
  String homeCardYearRecapOffered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offerts',
      one: '1 offert',
      zero: '0 offert',
    );
    return '$_temp0';
  }

  @override
  String homeCardYearRecapAwaited(String wish, String year) {
    return 'Et $wish qui t\'attendait depuis $year';
  }

  @override
  String get homeCardYearRecapAction => 'Découvrir';

  @override
  String yearRecapScreenTitle(String year) {
    return 'Ton année Wishy $year';
  }

  @override
  String yearRecapReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs reçus',
      one: '1 wish reçu',
      zero: '0 wish reçu',
    );
    return '$_temp0';
  }

  @override
  String yearRecapOffered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs offerts',
      one: '1 wish offert',
      zero: '0 wish offert',
    );
    return '$_temp0';
  }

  @override
  String yearRecapLongestAwaited(String wish, String date) {
    return 'Le plus attendu : $wish, sur ta liste depuis $date';
  }

  @override
  String yearRecapMostGifted(String pseudo) {
    return 'Ton ami le plus gâté : $pseudo';
  }

  @override
  String get yearRecapBack => 'Retour';

  @override
  String yearRecapProfileIntro(String year) {
    return 'En $year, j\'étais';
  }

  @override
  String get yearRecapShareButton => 'Partager mon année';

  @override
  String yearRecapShareImageHeader(String year) {
    return 'Mon année $year';
  }

  @override
  String get yearRecapShareFooter => 'Et toi, t\'es qui ?';

  @override
  String yearRecapShareText(String year) {
    return 'Mon année Wishy $year · wishy-app.fr';
  }

  @override
  String get yearRecapProfilePatientTitle =>
      'Le marathonien / La marathonienne';

  @override
  String get yearRecapProfilePatientTagline =>
      'Je l\'ai voulu. J\'ai attendu. Je l\'ai eu.';

  @override
  String get yearRecapProfilePereNoelDiscretTitle =>
      'Le Père Noël / La Mère Noël';

  @override
  String get yearRecapProfilePereNoelDiscretTagline =>
      'Personne ne sait que c\'était moi.';

  @override
  String get yearRecapProfileGateTitle => 'Le gâté / La gâtée';

  @override
  String get yearRecapProfileGateTagline =>
      'J\'ai été très sage. Enfin, je crois.';

  @override
  String get yearRecapProfileEquilibristeTitle => 'L\'équilibriste';

  @override
  String get yearRecapProfileEquilibristeTagline => 'Donnant, donnant.';

  @override
  String get yearRecapProfileReveurTitle => 'Le rêveur / La rêveuse';

  @override
  String get yearRecapProfileReveurTagline => 'Rêver, c\'est gratuit.';

  @override
  String get yearRecapProfileRassembleurTitle =>
      'Le rassembleur / La rassembleuse';

  @override
  String get yearRecapProfileRassembleurTagline =>
      'Plus on est de fous, plus on offre.';

  @override
  String get yearRecapProfileAmiFideleTitle => 'L\'ami fidèle / L\'amie fidèle';

  @override
  String get yearRecapProfileAmiFideleTagline =>
      'Cette personne se reconnaîtra.';

  @override
  String get yearRecapProfileDernierMomentTitle =>
      'Le roi / La reine du dernier moment';

  @override
  String get yearRecapProfileDernierMomentTagline =>
      'Je travaille mieux sous pression.';

  @override
  String get yearRecapProfileOrganiseTitle => 'L\'organisé / L\'organisée';

  @override
  String get yearRecapProfileOrganiseTagline =>
      'Papier cadeau à peine déchiré, liste déjà à jour.';

  @override
  String get yearRecapProfileMinimalisteTitle =>
      'Le minimaliste / La minimaliste';

  @override
  String get yearRecapProfileMinimalisteTagline => 'Peu, mais bien.';

  @override
  String yearRecapReceivedShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reçus',
      one: '1 reçu',
      zero: '0 reçu',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatPatient(int days, String wish) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
      zero: '0 jour',
    );
    return '$_temp0 pour $wish';
  }

  @override
  String yearRecapStatPatientShare(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours d\'attente',
      one: '1 jour d\'attente',
      zero: '0 jour d\'attente',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatOfferedReceived(String offered, String received) {
    return '$offered, $received';
  }

  @override
  String yearRecapStatReveur(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs ajoutés',
      one: '1 wish ajouté',
      zero: '0 wish ajouté',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatRassembleur(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux amis',
      one: '1 nouvel ami',
      zero: '0 nouvel ami',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatAmiFidele(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cadeaux pour la même personne',
      one: '1 cadeau pour la même personne',
      zero: '0 cadeau pour la même personne',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatDernierMoment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cadeaux réservés au dernier moment',
      one: '1 cadeau réservé au dernier moment',
      zero: '0 cadeau réservé au dernier moment',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatOrganise(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishs cochés le jour J',
      one: '1 wish coché le jour J',
      zero: '0 wish coché le jour J',
    );
    return '$_temp0';
  }

  @override
  String priceConvertedApprox(String amount) {
    return 'environ $amount';
  }

  @override
  String homeCardReceiptRequestOverline(String pseudo) {
    return 'Demande de $pseudo';
  }

  @override
  String get homeCardReceiptRequestOverlineNoPseudo =>
      'Une question sur un cadeau';

  @override
  String homeCardReceiptRequestTitle(String pseudo, String wish) {
    return '$pseudo pense t\'avoir offert $wish. Tu l\'as bien reçu ?';
  }

  @override
  String homeCardReceiptRequestTitleNoPseudo(String wish) {
    return 'Quelqu\'un pense t\'avoir offert $wish. Tu l\'as bien reçu ?';
  }

  @override
  String homeCardReceiptConfirmedTitle(String pseudo, String wish) {
    return '$pseudo a bien reçu $wish';
  }

  @override
  String homeCardReceiptConfirmedTitleNoPseudo(String wish) {
    return '$wish a bien été reçu';
  }

  @override
  String get homeCardReceiptConfirmedBody =>
      'Ton cadeau est arrivé à bon port.';

  @override
  String get receiptRequestAnswerReceived => 'Oui, reçu';

  @override
  String get receiptRequestAnswerNotYet => 'Pas encore';

  @override
  String receiptRequestOwnerQuestion(String pseudo) {
    return '$pseudo pense t\'avoir offert ce wish. Tu l\'as bien reçu ?';
  }

  @override
  String get receiptRequestOwnerQuestionNoPseudo =>
      'Quelqu\'un pense t\'avoir offert ce wish. Tu l\'as bien reçu ?';

  @override
  String receiptRequestAnswered(String pseudo) {
    return 'C\'est noté, on prévient $pseudo';
  }

  @override
  String get receiptRequestAnsweredNoPseudo => 'C\'est noté';

  @override
  String get receiptRequestNoLongerWaiting =>
      'Cette demande n\'attend plus de réponse';

  @override
  String get receiptRequestSendButton => 'Demander s\'il a été reçu';

  @override
  String receiptSheetAskExplanation(String pseudo) {
    return '$pseudo pourra confirmer avoir bien reçu ce cadeau. La demande lui dira qu\'il vient de toi : si c\'est encore une surprise, attends de l\'avoir offert.';
  }

  @override
  String get receiptSheetAskExplanationNoPseudo =>
      'Le propriétaire de la liste pourra confirmer avoir bien reçu ce cadeau. La demande lui dira qu\'il vient de toi : si c\'est encore une surprise, attends de l\'avoir offert.';

  @override
  String get receiptRequestSent => 'Demande envoyée';

  @override
  String get receiptRequestCancelButton => 'Annuler la demande';

  @override
  String receiptRequestNotYetStatus(String pseudo) {
    return '$pseudo ne l\'a pas encore reçu';
  }

  @override
  String get receiptRequestNotYetStatusNoPseudo => 'Pas encore reçu';

  @override
  String receiptRequestAskAgainOn(String date) {
    return 'Tu pourras redemander à partir du $date';
  }

  @override
  String get receiptRequestAskAgainButton => 'Redemander';

  @override
  String receiptRequestReceivedStatus(String pseudo) {
    return '$pseudo a confirmé l\'avoir reçu';
  }

  @override
  String get receiptRequestReceivedStatusNoPseudo => 'Réception confirmée';

  @override
  String get receiptRequestAlreadyGiven =>
      'Ce cadeau est déjà marqué comme reçu';

  @override
  String get receiptRequestTooSoon =>
      'Tu pourras redemander dans quelques jours';

  @override
  String get bookingAlreadyReceived =>
      'Ton cadeau a été reçu, ta réservation ne peut plus changer';

  @override
  String receiptPillOwner(String pseudo) {
    return '$pseudo : tu l\'as reçu ?';
  }

  @override
  String get receiptPillOwnerGeneric => 'Tu l\'as reçu ?';

  @override
  String get receiptPillPending => 'Demande envoyée';

  @override
  String get receiptPillNotYet => 'Pas encore reçu';

  @override
  String receiptPillReceived(String pseudo) {
    return 'Reçu par $pseudo';
  }

  @override
  String get receiptPillReceivedNoPseudo => 'Reçu';

  @override
  String get receiptSheetTitle => 'Confirmation de réception';

  @override
  String get receiptSheetAskTitle => 'Ton cadeau est bien arrivé ?';

  @override
  String get receiptSheetAskButton => 'Demander une confirmation';

  @override
  String receiptSheetOwnerBody(String pseudo) {
    return 'On préviendra $pseudo de ta réponse.';
  }

  @override
  String get receiptSheetOwnerBodyNoPseudo =>
      'On préviendra la personne qui l\'a offert de ta réponse.';

  @override
  String receiptSheetRequestedOn(String date) {
    return 'Demandé le $date';
  }

  @override
  String receiptSheetOnDate(String date) {
    return 'Le $date';
  }

  @override
  String receiptSheetWaiting(String pseudo) {
    return '$pseudo n\'a pas encore répondu';
  }

  @override
  String get receiptSheetWaitingNoPseudo => 'En attente d\'une réponse';

  @override
  String get bookedWishReceiptPending => 'Demande envoyée';

  @override
  String get bookedWishReceiptNotYet => 'Pas encore reçu';

  @override
  String get wishReceiptRequestBadge => 'Confirmation de réception demandée';

  @override
  String get pushChannelFriendsName => 'Amis';

  @override
  String get pushChannelFriendsDescription =>
      'Demandes d\'amis et nouveaux amis';

  @override
  String get pushChannelFriendBirthdaysName => 'Anniversaires';

  @override
  String get pushChannelFriendBirthdaysDescription =>
      'Les anniversaires de tes amis';

  @override
  String get pushChannelBookingsName => 'Réservations';

  @override
  String get pushChannelBookingsDescription => 'Réservations liées à tes wishs';

  @override
  String get pushChannelSharedListsName => 'Listes partagées';

  @override
  String get pushChannelSharedListsDescription =>
      'Invitations et ajouts dans les listes partagées';

  @override
  String get pushChannelReceiptRequestsName => 'Confirmations de réception';

  @override
  String get pushChannelReceiptRequestsDescription =>
      'Demandes de confirmation de réception d\'un cadeau';

  @override
  String get pushChannelRemindersName => 'Rappels';

  @override
  String get pushChannelRemindersDescription =>
      'Rappels pour ne pas oublier un cadeau';

  @override
  String get pushAskTitle => 'Être prévenu ?';

  @override
  String pushAskFriendRequestSent(String pseudo) {
    return 'Wishy te préviendra quand $pseudo acceptera ta demande.';
  }

  @override
  String get pushAskFriendRequestSentNoPseudo =>
      'Wishy te préviendra quand ta demande sera acceptée.';

  @override
  String get pushAskFriendRequestAccepted =>
      'Wishy te préviendra quand l\'anniversaire d\'un ami approche.';

  @override
  String get pushAskWishBooked =>
      'Wishy te préviendra si l\'un de tes cadeaux demande ton attention, par exemple une confirmation de réception.';

  @override
  String pushAskCollaboratorInvited(String pseudo) {
    return 'Wishy te préviendra quand $pseudo acceptera ton invitation.';
  }

  @override
  String get pushAskCollaboratorInvitedNoPseudo =>
      'Wishy te préviendra quand tes amis accepteront ton invitation.';

  @override
  String get pushAskInvitationAccepted =>
      'Wishy te préviendra quand quelqu\'un ajoute un souhait à cette liste.';

  @override
  String pushAskReceiptRequested(String pseudo) {
    return 'Wishy te préviendra quand $pseudo confirmera la réception.';
  }

  @override
  String get pushAskReceiptRequestedNoPseudo =>
      'Wishy te préviendra quand le propriétaire de la liste confirmera la réception.';

  @override
  String get pushAskActivate => 'Activer';

  @override
  String get pushAskLater => 'Plus tard';

  @override
  String get groupGiftOverTarget =>
      'Ce montant dépasse ce qu\'il reste à réunir.';

  @override
  String get groupGiftReceived => 'Ce cadeau a déjà été reçu.';

  @override
  String get groupGiftDisabled => 'Ce wish n\'est plus un cadeau commun.';

  @override
  String get wishIsGroupGift => 'Ce wish est devenu un cadeau commun.';

  @override
  String get wishHasBookings =>
      'Ce wish est déjà réservé : il ne peut pas devenir un cadeau commun.';

  @override
  String get groupGiftHasContributions =>
      'Des amis participent déjà : ce wish reste un cadeau commun.';

  @override
  String get groupGiftCurrencyLocked =>
      'Des amis participent déjà : la devise ne peut plus changer.';

  @override
  String get groupGiftLabel => 'Cadeau commun';

  @override
  String get groupGiftSwitchDescription =>
      'Tes amis participent d\'un montant au lieu de le réserver.';

  @override
  String get groupGiftSwitchNeedsPrice =>
      'Ajoute un prix : c\'est l\'objectif que tes amis réuniront.';

  @override
  String get groupGiftFormHelp =>
      'Le prix devient l\'objectif. Wishy n\'encaisse rien : ajoute le lien de ta cagnotte si tu en as une.';

  @override
  String get groupGiftPotUrlLabel => 'Lien de la cagnotte (optionnel)';

  @override
  String get groupGiftLockedByContributions =>
      'Des amis participent déjà : ce wish reste un cadeau commun, dans cette devise.';

  @override
  String get groupGiftNeedsPrice =>
      'Un cadeau commun a besoin d\'un prix : c\'est l\'objectif à atteindre.';

  @override
  String groupGiftCardProgress(String percent, String target) {
    return '$percent de $target';
  }

  @override
  String get unknownUser => 'Utilisateur inconnu';

  @override
  String get groupGiftContribute => 'Participer';

  @override
  String get groupGiftModify => 'Modifier ma participation';

  @override
  String get groupGiftWithdraw => 'Retirer ma participation';

  @override
  String get groupGiftWithdrawDialogTitle => 'Retirer ta participation';

  @override
  String get groupGiftWithdrawDialogExplanation =>
      'Es-tu sûr de vouloir retirer ta participation à ce cadeau commun ?';

  @override
  String get groupGiftContributionSaved => 'Ta participation est enregistrée.';

  @override
  String get groupGiftContributionWithdrawn => 'Ta participation est retirée.';

  @override
  String get groupGiftOpenPot => 'Ouvrir la cagnotte';

  @override
  String get groupGiftProgressHidden =>
      'Tes amis peuvent y participer d\'un montant. La progression reste une surprise.';

  @override
  String groupGiftRaised(String raised, String target) {
    return '$raised réunis sur $target';
  }

  @override
  String groupGiftRemaining(String amount) {
    return 'Reste $amount';
  }

  @override
  String get groupGiftComplete => 'Objectif atteint';

  @override
  String groupGiftMyContribution(String amount) {
    return 'Ta participation : $amount';
  }

  @override
  String groupGiftNamesAnd(String names, String last) {
    return '$names et $last';
  }

  @override
  String groupGiftNamesAndOthers(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres',
      one: '1 autre',
    );
    return '$names et $_temp0';
  }

  @override
  String groupGiftAmountOverRemaining(String amount) {
    return 'Il reste $amount à réunir.';
  }

  @override
  String groupGiftTheRest(String amount) {
    return 'Le reste · $amount';
  }

  @override
  String get groupGiftNoMoneyReminder =>
      'Wishy n\'encaisse rien : tu règles l\'organisateur ou la cagnotte toi-même.';

  @override
  String homeCardContributionReminderTitle(String wish) {
    return 'Tu participes à $wish';
  }

  @override
  String homeCardRemovedContributionTitle(String pseudo, String wish) {
    return '$pseudo a retiré $wish auquel tu participais';
  }

  @override
  String get homeCardRemovedContributionTitleNoPseudo =>
      'Un cadeau commun auquel tu participais a été retiré';

  @override
  String get homeCardRemovedContributionBody =>
      'Si tu as déjà versé ta part, vois avec l\'organisateur. Sinon, sa liste a d\'autres idées.';

  @override
  String get homeCardRemovedContributionBodyNoList =>
      'Si tu as déjà versé ta part, vois avec l\'organisateur.';

  @override
  String get groupGiftCurrencyChanged =>
      'La devise de ce wish vient de changer. Vérifie le montant et réessaie.';
}
