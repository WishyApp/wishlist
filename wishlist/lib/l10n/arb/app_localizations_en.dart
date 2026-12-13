// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Wishy';

  @override
  String get emailField => 'Email';

  @override
  String get validEmailError => 'Please enter a valid email address';

  @override
  String get passwordField => 'Password';

  @override
  String get passwordRequirementMinLength => 'At least 8 characters';

  @override
  String get passwordRequirementUppercase => 'At least one uppercase letter';

  @override
  String get passwordRequirementLowercase => 'At least one lowercase letter';

  @override
  String get passwordRequirementNumber => 'At least one number';

  @override
  String get passwordRequirementSpecialChar =>
      'At least one special character (- _ ! ? @, etc.)';

  @override
  String get passwordSecurityError =>
      'Password does not meet all security requirements';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Sign up';

  @override
  String get dontHaveAccount => 'Don\'t have an account ?\nCreate one !';

  @override
  String get haveAccount => 'Already have an account ?\nSign in !';

  @override
  String get socialSignInSeparator => 'or';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get googleSignInSafariUnavailable =>
      'Google sign-in needs Safari. Use your email or Apple.';

  @override
  String get googleSignInNoAccount =>
      'Google sign-in failed. Add a Google account to the phone, or use your email.';

  @override
  String get invalidLoginCredentials => 'Invalid login credentials';

  @override
  String get userAlreadyRegistered => 'This email is already registered';

  @override
  String get emailNotConfirmed =>
      'Your email isn\'t confirmed yet. Open the link we emailed you, then sign in again.';

  @override
  String get genericError => 'An error occurred, please try again!';

  @override
  String get inputTooLong => 'The input is too long.';

  @override
  String get wishReceivedByOthers =>
      'Other people received this wish too: it stays in your received wishes.';

  @override
  String get wishOverbooked =>
      'This wish has just been booked by someone else. Refresh and try again.';

  @override
  String get wishQuantityBelowBooked =>
      'You can\'t lower the quantity: part of this wish is already booked.';

  @override
  String get networkError =>
      'Connection problem. Check your network and try again.';

  @override
  String get networkErrorTitle => 'Connection problem';

  @override
  String get networkErrorDescription =>
      'Your internet connection seems to be down or too slow. Check your Wi-Fi or mobile data, then try again.';

  @override
  String get loadingErrorTitle => 'This page couldn\'t be loaded';

  @override
  String get loadingErrorDescription =>
      'The problem is probably on our side. Try again in a few moments.';

  @override
  String get retryButton => 'Try again';

  @override
  String get updateRequiredTitle => 'Update required';

  @override
  String get updateRequiredDescription =>
      'This version of Wishy is no longer supported. Update the app to keep going.';

  @override
  String get updateRequiredNoLinkIosDescription =>
      'This version of Wishy is no longer supported. Update the app from TestFlight to keep going.';

  @override
  String get updateRequiredNoLinkAndroidDescription =>
      'This version of Wishy is no longer supported. Update the app from the Play Store to keep going.';

  @override
  String get updateAvailableTitle => 'New version available';

  @override
  String get updateAvailableMessage =>
      'Update Wishy to get the latest improvements.';

  @override
  String get updateAvailableNoLinkIosMessage =>
      'Update Wishy from TestFlight to get the latest improvements.';

  @override
  String get updateAvailableNoLinkAndroidMessage =>
      'Update Wishy from the Play Store to get the latest improvements.';

  @override
  String get updateButton => 'Update';

  @override
  String get updateLaterButton => 'Later';

  @override
  String get updateReadyMessage => 'Update ready';

  @override
  String get updateRestartButton => 'Restart';

  @override
  String get updateDownloadFailedMessage => 'The update download failed';

  @override
  String get updateOpenStoreButton => 'Open Play Store';

  @override
  String get pseudoField => 'Pseudo';

  @override
  String get validPseudoError => 'Pseudo cannot be empty';

  @override
  String get pseudoAlreadyExists => 'This pseudo is already used';

  @override
  String get savePseudo => 'Save';

  @override
  String get pseudoStepTitle => 'Pick your pseudo';

  @override
  String get pseudoStepExplanation =>
      'It\'s the name your friends will see in Wishy.';

  @override
  String get pseudoStepSignOut => 'Sign out';

  @override
  String get bookedWishesScreenTitle => 'Bookings';

  @override
  String get bookedWishesEmptyTitle => 'No bookings';

  @override
  String get bookedWishesEmptyCallToAction =>
      'Explore your friends\' wishlists';

  @override
  String get settingsScreenTitle => 'Settings';

  @override
  String get settingsScreenEmail => 'Email';

  @override
  String get settingsScreenEmailModify => 'Modify';

  @override
  String get settingsScreenDisconnect => 'Disconnect';

  @override
  String get settingsScreenDisconnectDialogTitle => 'Disconnect';

  @override
  String get settingsScreenDisconnectDialogExplanation =>
      'Are you sure you want to disconnect ?';

  @override
  String get settingsScreenPasswordModify => 'Change my password';

  @override
  String get changePasswordScreenTitle => 'Password';

  @override
  String get oldPasswordField => 'Old password';

  @override
  String get newPasswordField => 'New password';

  @override
  String get confirmNewPasswordField => 'Confirm new password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get oldPasswordIncorrect => 'Incorrect old password.';

  @override
  String get changePasswordConfirm => 'Change';

  @override
  String get newPasswordShouldBeDifferent =>
      'New password should be different from the old one.';

  @override
  String get passwordTooWeak =>
      'This password is too weak, please choose another one.';

  @override
  String get reauthenticationNeeded =>
      'Your session has expired, please start again.';

  @override
  String get changePseudoScreenTitle => 'Pseudo';

  @override
  String get newPseudoField => 'New pseudo';

  @override
  String get changePseudoConfirm => 'Change';

  @override
  String get changePseudoSuccess => 'Pseudo changed successfully!';

  @override
  String get editProfileScreenTitle => 'Edit profile';

  @override
  String get editProfilePseudo => 'Pseudo';

  @override
  String get editProfileBirthday => 'Birthday';

  @override
  String get editProfileBirthdayNotSet => 'Not set';

  @override
  String get editProfileFriendName => 'Private name';

  @override
  String get editProfileFriendNameNotSet => 'Not set';

  @override
  String get editProfilePrivacy =>
      'Only your friends see your birthday and your private name. Your pseudo and photo are visible to everyone.';

  @override
  String get changeBirthdayScreenTitle => 'Birthday';

  @override
  String get changeBirthdayExplanation => 'Only your friends will see it.';

  @override
  String get changeBirthdayConfirm => 'Save';

  @override
  String get changeBirthdayRemove => 'Remove my birthday';

  @override
  String get changeBirthdaySuccess => 'Birthday saved!';

  @override
  String get changeBirthdayRemoved => 'Birthday removed!';

  @override
  String get changeFriendNameScreenTitle => 'Private name';

  @override
  String get changeFriendNameExplanation =>
      'Only your friends will see you under this name, instead of your pseudo.';

  @override
  String get friendNameField => 'Private name';

  @override
  String get friendNameRequired => 'Write the name your friends will see';

  @override
  String get friendNameInvalid =>
      'This name is not valid: check its length and characters';

  @override
  String get friendNameTooLong => 'This name is too long';

  @override
  String get changeFriendNameConfirm => 'Save';

  @override
  String get changeFriendNameRemove => 'Remove this name';

  @override
  String get changeFriendNameSuccess => 'Private name saved!';

  @override
  String get changeFriendNameRemoved =>
      'Name removed: your friends will see your pseudo';

  @override
  String get birthdayStepTitle => 'When is your birthday?';

  @override
  String get birthdayStepExplanation => 'Only your friends will see it.';

  @override
  String get birthdayStepLater => 'Later';

  @override
  String friendBirthdayBadge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days d',
      one: 'tomorrow',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String friendBirthdayWithCountdown(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
      zero: 'today!',
    );
    return '$date · $_temp0';
  }

  @override
  String friendDetailsBirthdayLine(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days d',
      one: 'tomorrow',
      zero: 'today!',
    );
    return '$date · $_temp0';
  }

  @override
  String get changePasswordSuccess => 'Password changed successfully!';

  @override
  String get settingsScreenDeleteAccount => 'Delete my account';

  @override
  String get settingsScreenDeleteAccountDialogTitle => 'Delete my account';

  @override
  String get settingsScreenDeleteAccountDialogExplanation =>
      'Are you sure you want to delete your account? This action is irreversible and all your data will be permanently deleted.';

  @override
  String get deleteAccountSuccess => 'Account deleted successfully!';

  @override
  String get confirmDialogConfirmButtonLabel => 'OK';

  @override
  String get noWishlist => 'No wishlist';

  @override
  String get createButton => 'Create';

  @override
  String get createWishlist => 'Create a wishlist';

  @override
  String get name => 'Name';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get closeDialog => 'Dismiss the contextual window';

  @override
  String get fiendsScreenTitle => 'Friends';

  @override
  String get noFriend => 'No friend';

  @override
  String get addButton => 'Add';

  @override
  String get emailOrPseudoHint => 'Email or pseudo';

  @override
  String get noUserFound => 'No user found';

  @override
  String get friendDetailsRemove => 'Remove';

  @override
  String get removeFriendConfirmation =>
      'Are you sure you want to remove this friend?';

  @override
  String get removeFriendSuccess => 'Friend removed successfully!';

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
  String get friendDetailsMutualFriendsTitle => 'Mutual friends';

  @override
  String get friendDetailsNoMutualFriends => 'No mutual friends';

  @override
  String get seeAll => 'See all';

  @override
  String get hide => 'Hide';

  @override
  String get friendDetailsWishlistsTitle => 'Public wishlists';

  @override
  String get wishlistsScreenTitle => 'Wishlists';

  @override
  String get wishlistStatusPending => 'Pending';

  @override
  String get wishlistStatusBooked => 'Booked';

  @override
  String get wishlistSearchHint => 'Search for a wish...';

  @override
  String get bookedWishesSearchHint => 'By wish or pseudo...';

  @override
  String get wishlistNoWish => 'No wish';

  @override
  String get wishlistNoWishBooked => 'No wish booked';

  @override
  String get wishlistNoWishBookedDisplayed =>
      'You chose not to display booked wishes';

  @override
  String get wishlistAddWish => 'Add a wish';

  @override
  String get createWishBottomSheetTitle => 'Create a wish';

  @override
  String get createWishSuccess => 'Wish created successfully!';

  @override
  String get editWishBottomSheetTitle => 'Edit a wish';

  @override
  String get deleteWish => 'Delete wish';

  @override
  String get deleteWishConfirmationMessage =>
      'Are you sure you want to delete this wish?';

  @override
  String get deleteWishSuccess => 'Wish deleted successfully!';

  @override
  String get editButton => 'Edit';

  @override
  String get wishNameLabel => 'Name';

  @override
  String get settingsCurrency => 'Currency';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguagePhone => 'Phone language';

  @override
  String get languagePickerTitle => 'App language';

  @override
  String get currencyPickerTitle => 'Currency';

  @override
  String get currencyPickerSearchHint => 'Search for a currency';

  @override
  String get currencyPickerAllCurrencies => 'All currencies';

  @override
  String get currencyPickerChangeTooltip => 'Change currency';

  @override
  String get wishPriceLabel => 'Price';

  @override
  String get wishQuantityLabel => 'Quantity';

  @override
  String get wishLinkLabel => 'Link';

  @override
  String get wishDescriptionLabel => 'Description';

  @override
  String get wishImageLabel => 'Wish image';

  @override
  String get uploadImage => 'Upload Image';

  @override
  String get wishNameError => 'Wish name is required';

  @override
  String get notNullError => 'This field is required';

  @override
  String get invalidNumber => 'Invalid number';

  @override
  String numberRangeError(Object max, Object min) {
    return 'Enter a number between $min and $max';
  }

  @override
  String get openLink => 'Open link';

  @override
  String get paste => 'Paste';

  @override
  String get linkNotValid => 'The link is not valid!';

  @override
  String get wishLinkTooLong => 'The link is too long (2048 characters max).';

  @override
  String get iWantToGiveIt => 'I want to give it';

  @override
  String get addToFavourites => 'Add to favourites';

  @override
  String get removeFromFavourites => 'Remove from favourites';

  @override
  String get cancelBooking => 'Cancel my booking';

  @override
  String get modifyBooking => 'Modify my booking';

  @override
  String get modifyCompletedQuantity => 'Modify completed quantity';

  @override
  String get completedWishOptions => 'Wish options';

  @override
  String get modifyCompletionDate => 'Change the completion date';

  @override
  String get cancelBookingDialogTitle => 'Cancel booking';

  @override
  String get cancelBookingDialogExplanation =>
      'Are you sure you want to cancel this booking?';

  @override
  String get noDescription => 'No description';

  @override
  String get save => 'Save';

  @override
  String get updateSuccess => 'Update successfully completed!';

  @override
  String get deleteWishlist => 'Delete my wishlist';

  @override
  String get deleteWishlistConfirmation =>
      'Are you sure you want to delete this wishlist?';

  @override
  String get deleteWishlistWishesWarning =>
      'Uncompleted wishes will be deleted. Completed wishes will remain in your history.';

  @override
  String get deleteWishlistSuccess => 'Wishlist successfully deleted!';

  @override
  String get leaveWishlist => 'Leave the wishlist';

  @override
  String get leaveWishlistConfirmation =>
      'You will no longer be a member of this wishlist unless you are invited again. The wishes you added stay in it, and you keep the ones you received.';

  @override
  String get leaveWishlistSuccess => 'You left the wishlist';

  @override
  String get deleteCollaborativeWishlistWarning =>
      'It will be deleted for the other members too.';

  @override
  String get collaborativeWishlistOwnerSettings =>
      'Visibility and bookings are set by the owner of the wishlist.';

  @override
  String get receivedOnCollaborativeWishlist =>
      'Received on a collaborative wishlist';

  @override
  String get wishlistMembers => 'Members';

  @override
  String cancelInvitationConfirmation(String pseudo) {
    return '$pseudo will no longer receive this invitation.';
  }

  @override
  String get wishlistPrivateCollaborativeDescription =>
      'Only its members can see it. Sharing with a link is turned off.';

  @override
  String get seeBookedWishesAllMembersNote =>
      'This setting applies to every member.';

  @override
  String sharedWishlistCreated(String pseudo) {
    return 'Wishlist created, invitation sent to $pseudo';
  }

  @override
  String get sharedWishlistInviteFailed =>
      'Wishlist created, but the invitation was not sent. You can invite from its settings.';

  @override
  String get friendsLoadError => 'Your friends could not be loaded.';

  @override
  String get wishlistOwnerRole => 'Owner';

  @override
  String get invitationPending => 'Invitation sent';

  @override
  String get inviteFriends => 'Invite friends';

  @override
  String get inviteButton => 'Invite';

  @override
  String get noFriendToInvite =>
      'All your friends are already members or invited.';

  @override
  String get inviteFriendsSuccess => 'Invitations sent';

  @override
  String get removeMember => 'Remove from the wishlist';

  @override
  String removeMemberConfirmation(String pseudo) {
    return '$pseudo will no longer see this wishlist. The wishes added by $pseudo stay in it.';
  }

  @override
  String get cancelInvitation => 'Cancel the invitation';

  @override
  String get homeCardPushOverline => 'Notifications';

  @override
  String get homeCardPushTitle => 'Turn on notifications so you miss nothing';

  @override
  String homeCardPushTitleFriend(String pseudo) {
    return 'Turn on notifications so you don’t miss $pseudo’s birthday';
  }

  @override
  String get homeCardPushAction => 'Turn on';

  @override
  String get homeCardInvitationOverline => 'Collaborative wishlist';

  @override
  String wishlistInvitationMessage(String ownerPseudo, String wishlistName) {
    return '$ownerPseudo invites you to join the wishlist “$wishlistName”';
  }

  @override
  String get acceptInvitation => 'Join';

  @override
  String get declineInvitation => 'Decline';

  @override
  String get invitationNoLongerValid => 'This invitation is no longer valid';

  @override
  String get invitationAccepted => 'You joined the wishlist';

  @override
  String get createSharedWishlist => 'Create a collaborative wishlist';

  @override
  String createSharedWishlistTitle(String pseudo) {
    return 'Collaborative wishlist with $pseudo';
  }

  @override
  String wishAddedBy(String pseudo) {
    return 'Added by $pseudo';
  }

  @override
  String get collaborativeWishlistLabel => 'Collaborative wishlist';

  @override
  String get wishlistDeleted => 'This wishlist has been deleted';

  @override
  String get wishlistNoLongerAvailable =>
      'This wishlist is no longer available';

  @override
  String get wishUnavailable => 'This wish is no longer available';

  @override
  String get sortWishs => 'Sort wishes';

  @override
  String get sortByFavorite => 'By favorites';

  @override
  String get sortByAlphabetical => 'By alphabetical order';

  @override
  String get sortByPrice => 'By price';

  @override
  String get sortByDate => 'By creation date';

  @override
  String get sortByCompletedAt => 'By completion date';

  @override
  String get sortByBookingCount => 'By booking count';

  @override
  String get selectQuantityToGive => 'How much would you like to offer?';

  @override
  String get selectQuantityToComplete => 'How many did you complete?';

  @override
  String get wishReservedSuccess => 'Wish reserved successfully!';

  @override
  String quantityCannotBeLowerThanBooked(Object bookedQuantity) {
    return 'Quantity cannot be lower than $bookedQuantity (already booked quantity)';
  }

  @override
  String get deleteSelectedWishes => 'Delete wishes';

  @override
  String get deleteSelectedWishConfirmation =>
      'Are you sure you want to delete this wish?';

  @override
  String deleteSelectedWishesConfirmation(int count) {
    return 'Are you sure you want to delete these $count wishes?';
  }

  @override
  String wishesDeleted(int count) {
    return '$count wishes deleted successfully!';
  }

  @override
  String get moveWishes => 'Move wishes';

  @override
  String get moveButton => 'Move';

  @override
  String get reintegrateWish => 'Restore a wish';

  @override
  String get reintegrateWishExplanation =>
      'The wishlist this wish came from has been deleted. Select the wishlist in which you want to restore it:';

  @override
  String get reintegrateButton => 'Restore';

  @override
  String get selectWishlist => 'Select a wishlist';

  @override
  String selectDestinationWishlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'these $count wishes',
      one: 'this wish',
    );
    return 'Select the wishlist where you want to move $_temp0:';
  }

  @override
  String get noOtherWishlistsAvailable => 'No other wishlists available';

  @override
  String get addToMyWishes => 'Add to my wishes';

  @override
  String get duplicateWish => 'Duplicate wish';

  @override
  String get copyWishDescription =>
      'Select the wishlist you want to add this wish to. You can edit it before saving.';

  @override
  String get noWishlistToCopyTo => 'You have no wishlist to add this wish to';

  @override
  String wishCopiedTo(String wishlist) {
    return 'Wish added to $wishlist!';
  }

  @override
  String get closeButton => 'Close';

  @override
  String get errorLoadingWishlists => 'Error loading wishlists';

  @override
  String wishesMoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes moved successfully!',
      one: 'Wish moved successfully!',
    );
    return '$_temp0';
  }

  @override
  String get avatarOptions => 'Avatar modification';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get imageOptions => 'Image upload';

  @override
  String get cropImageTitle => 'Crop image';

  @override
  String get cropImageCancel => 'Cancel';

  @override
  String get cropImageValidate => 'Confirm';

  @override
  String get removeImage => 'Remove image';

  @override
  String get removeImageConfirmation =>
      'Are you sure you want to remove this image?';

  @override
  String get avatarLoadError => 'Error loading image';

  @override
  String get forgotPasswordButton => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get forgotPasswordDescription =>
      'Please enter your email address to receive the password reset link.';

  @override
  String get forgotPasswordSendButton => 'Send';

  @override
  String get forgotPasswordEmailSent => 'A password reset email has been sent!';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get resetPasswordDescription => 'Enter your new password.';

  @override
  String get resetPasswordConfirm => 'Reset';

  @override
  String get resetPasswordSuccess =>
      'Password reset successfully! Please sign in with your new password.';

  @override
  String get resetPasswordLinkExpired =>
      'The reset link has expired. Please request a new one.';

  @override
  String get settingsSignedInAs => 'Signed in as';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsTermsOfUse => 'Terms of use';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsCrashReports => 'Send crash reports';

  @override
  String get settingsCrashReportsDescription =>
      'When the app crashes or hits an error, technical details are sent to us so we can fix the problem.';

  @override
  String get completedWishesScreenTitle => 'Completed wishes';

  @override
  String get completedWishesEmptyTitle => 'No completed wishes';

  @override
  String get markWishAsCompleted => 'Mark as completed';

  @override
  String get unmarkWishAsCompleted => 'Remove from completed';

  @override
  String get unmarkWishConfirmTitle => 'Remove from completed';

  @override
  String unmarkWishConfirmMessage(String wishlistName) {
    return 'This wish will become visible again in the wishlist \"$wishlistName\".';
  }

  @override
  String get unmarkWishArchivedConfirmMessage =>
      'Choose a wishlist in which to restore this wish.';

  @override
  String get deletedWishlist => 'Deleted wishlist';

  @override
  String get friendCompletedWishesTitle => 'Completed wishes';

  @override
  String get seeAllCompletedWishes => 'See all';

  @override
  String completionDateDialogTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'When did you receive them?',
      one: 'When did you receive it?',
    );
    return '$_temp0';
  }

  @override
  String completionDateDialogExplanation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Select the date these $count wishes were given to you.',
      one: 'Select the date this wish was given to you.',
    );
    return '$_temp0';
  }

  @override
  String get completeButton => 'Complete';

  @override
  String get continueButton => 'Continue';

  @override
  String wishesCompletedSnackBar(int count) {
    return 'Added to your completed wishes!';
  }

  @override
  String get snackBarSeeAction => 'See';

  @override
  String get relativeDateToday => 'Today';

  @override
  String get relativeDateYesterday => 'Yesterday';

  @override
  String relativeDateDaysAgo(int count) {
    return '$count days ago';
  }

  @override
  String relativeDateWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: '1 week ago',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesTabToGive => 'To give';

  @override
  String get bookedWishesTabGiven => 'Given';

  @override
  String bookedWishesToGiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to give',
      one: '1 to give',
    );
    return '$_temp0';
  }

  @override
  String bookedWishesGivenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count given',
      one: '1 given',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesNothingToGive =>
      'Nothing left to give: everything was received';

  @override
  String get bookedWishesNothingGiven =>
      'Booked wishes your friends received will show up here';

  @override
  String bookedWishReceivedOn(String date) {
    return 'Received on $date';
  }

  @override
  String wishlistSelectionCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'selected',
    );
    return '$_temp0';
  }

  @override
  String wishlistSelectionCount(int count) {
    return '$count selected';
  }

  @override
  String get wishlistSelectAll => 'Select all';

  @override
  String get wishlistExitSelection => 'Exit selection';

  @override
  String get wishlistSelectionComplete => 'Complete';

  @override
  String get wishlistSelectionMove => 'Move';

  @override
  String get wishlistSelectionDelete => 'Delete';

  @override
  String get wishlistSettingsTitle => 'Settings';

  @override
  String get wishlistNameLabel => 'Wishlist name';

  @override
  String get wishlistNameRequired => 'Give your wishlist a name';

  @override
  String get wishlistColorLabel => 'Color';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorPurple => 'Purple';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorChristmas => 'Christmas';

  @override
  String get publicWishlistLabel => 'Public wishlist';

  @override
  String get wishlistPublicDescription =>
      'Your loved ones can see it and you can share it with a link.';

  @override
  String get wishlistPrivateDescription =>
      'Only you can see it. Sharing with a link is turned off.';

  @override
  String get seeBookedWishesLabel => 'See what is booked';

  @override
  String get seeBookedWishesOnDescription =>
      'You can see which wishes have been booked. Goodbye surprise!';

  @override
  String get seeBookedWishesOffDescription =>
      'You don\'t know what has been booked: the surprise stays whole.';

  @override
  String get deleteButton => 'Delete';

  @override
  String get unsavedChangesTitle => 'Leave without saving?';

  @override
  String get unsavedChangesMessage => 'Your changes will be lost.';

  @override
  String get unsavedChangesLeave => 'Leave without saving';

  @override
  String get unsavedChangesKeepEditing => 'Keep editing';

  @override
  String get wishlistSettingsMembersOnly =>
      'Only the members of this wishlist can change its settings';

  @override
  String get homeMyWishlists => 'My wishlists';

  @override
  String get homeNoWishlist => 'No wishlist yet';

  @override
  String homeReceivedWishes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes received',
      one: '1 wish received',
    );
    return '$_temp0';
  }

  @override
  String get homeCardHide => 'Hide';

  @override
  String get homeCardLater => 'Later';

  @override
  String get homeCardHidden => 'Card hidden';

  @override
  String homeCardPostponed(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Postponed for $days days',
      one: 'Postponed to tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get homeCardFriendBirthdayTodayOverline => 'It\'s today!';

  @override
  String homeCardFriendBirthdayTodayTitle(String pseudo) {
    return 'Happy birthday to $pseudo';
  }

  @override
  String get homeCardSeeTheirList => 'See their list';

  @override
  String homeCardFriendBirthdaySoonTitle(String pseudo) {
    return '$pseudo\'s birthday';
  }

  @override
  String get homeCardSeeTheirWishlists => 'See their wishlists';

  @override
  String homeCardAfterPartyBirthdayOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Your birthday was $days days ago',
      one: 'Your birthday was yesterday',
    );
    return '$_temp0';
  }

  @override
  String homeCardAfterPartyChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Christmas was $days days ago',
      one: 'Christmas was yesterday',
    );
    return '$_temp0';
  }

  @override
  String get homeCardAfterPartyChristmasTitle => 'Did Santa come by?';

  @override
  String get homeCardAfterPartyBirthdayTitle => 'Were you spoiled?';

  @override
  String get homeCardAfterPartyAction => 'Tick what I received';

  @override
  String get homeCardAfterPartyNoList =>
      'Open the right list below to tick what you received.';

  @override
  String homeCardBookedReminderBirthdayOverline(String pseudo, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
      zero: 'today',
    );
    return 'Reminder · $pseudo\'s birthday is $_temp0';
  }

  @override
  String homeCardBookedReminderChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Christmas is in $days days',
      one: 'Christmas is tomorrow',
      zero: 'it\'s Christmas today',
    );
    return 'Reminder · $_temp0';
  }

  @override
  String homeCardBookedReminderTitle(String wish) {
    return 'You booked $wish';
  }

  @override
  String get homeCardSeeTheWish => 'See the wish';

  @override
  String homeCardRemovedOverline(String pseudo) {
    return 'A change at $pseudo\'s';
  }

  @override
  String get homeCardRemovedOverlineNoPseudo => 'A change in a wishlist';

  @override
  String homeCardRemovedTitle(String pseudo, String wish) {
    return '$pseudo removed $wish, which you had booked';
  }

  @override
  String get homeCardRemovedTitleNoPseudo =>
      'A wish you had booked was removed';

  @override
  String get homeCardRemovedBody =>
      'If you already bought it, you can still give it. If not, their list has other ideas.';

  @override
  String get homeCardRemovedBodyNoList =>
      'If you already bought it, you can still give it.';

  @override
  String homeCardAcceptedTitle(String pseudo) {
    return '$pseudo accepted your request';
  }

  @override
  String homeCardChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Christmas is in $days days',
      one: 'Christmas is tomorrow',
      zero: 'The big day',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your list \"$name\" has $count wishes',
      one: 'Your list \"$name\" has 1 wish',
      zero: 'Your list \"$name\" is empty',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitleNoCount(String name) {
    return 'Your list \"$name\"';
  }

  @override
  String get homeCardChristmasListAction => 'Complete it';

  @override
  String get homeCardChristmasNoListTitle => 'Christmas is coming';

  @override
  String get homeCardChristmasNoListAction => 'Create my Christmas list';

  @override
  String get homeCardChristmasDayTitle => 'Did Santa read your list?';

  @override
  String get homeCardChristmasDayAction => 'See my list';

  @override
  String homeCardOnboardingStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get homeCardOnboardingWishlistTitle => 'Create your first wishlist';

  @override
  String get homeCardOnboardingWishlistAction => 'Create a wishlist';

  @override
  String get homeCardOnboardingFriendTitle => 'Add a friend';

  @override
  String get homeCardOnboardingFriendAction => 'Add a friend';

  @override
  String get homeCardOnboardingBirthdayTitle => 'Add your birthday';

  @override
  String get homeCardOnboardingBirthdayAction => 'Add';

  @override
  String get homeCardOnboardingPhotoTitle => 'Add a photo';

  @override
  String get homeCardOnboardingPhotoAction => 'Choose a photo';

  @override
  String homeCardStaleOverline(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return 'Untouched for $_temp0';
  }

  @override
  String homeCardStaleTitle(String name) {
    return 'Is \"$name\" still up to date?';
  }

  @override
  String get homeCardStaleConfirm => 'Yes, it\'s fine';

  @override
  String get homeCardStaleReview => 'Review it';

  @override
  String homeCardYearRecapOverline(String year) {
    return 'Your Wishy year $year';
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
      other: '$count given',
      one: '1 given',
    );
    return '$_temp0';
  }

  @override
  String homeCardYearRecapAwaited(String wish, String year) {
    return 'And $wish, which had been waiting for you since $year';
  }

  @override
  String get homeCardYearRecapAction => 'Discover';

  @override
  String yearRecapScreenTitle(String year) {
    return 'Your Wishy year $year';
  }

  @override
  String yearRecapReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes received',
      one: '1 wish received',
    );
    return '$_temp0';
  }

  @override
  String yearRecapOffered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes given',
      one: '1 wish given',
    );
    return '$_temp0';
  }

  @override
  String yearRecapLongestAwaited(String wish, String date) {
    return 'Most awaited: $wish, on your list since $date';
  }

  @override
  String yearRecapMostGifted(String pseudo) {
    return 'Your most spoiled friend: $pseudo';
  }

  @override
  String get yearRecapBack => 'Back';

  @override
  String yearRecapProfileIntro(String year) {
    return 'In $year, I was';
  }

  @override
  String get yearRecapShareButton => 'Share my year';

  @override
  String yearRecapShareImageHeader(String year) {
    return 'My year $year';
  }

  @override
  String get yearRecapShareFooter => 'And you, who are you?';

  @override
  String yearRecapShareText(String year) {
    return 'My Wishy year $year · wishy-app.fr';
  }

  @override
  String get yearRecapProfilePatientTitle => 'The patient one';

  @override
  String get yearRecapProfilePatientTagline =>
      'I wanted it. I waited. I got it.';

  @override
  String get yearRecapProfilePereNoelDiscretTitle => 'The secret Santa';

  @override
  String get yearRecapProfilePereNoelDiscretTagline =>
      'Nobody knows it was me.';

  @override
  String get yearRecapProfileGateTitle => 'The spoiled one';

  @override
  String get yearRecapProfileGateTagline => 'I was very good. I think.';

  @override
  String get yearRecapProfileEquilibristeTitle => 'The balancer';

  @override
  String get yearRecapProfileEquilibristeTagline => 'Give and take.';

  @override
  String get yearRecapProfileReveurTitle => 'The dreamer';

  @override
  String get yearRecapProfileReveurTagline => 'Dreaming is free.';

  @override
  String get yearRecapProfileRassembleurTitle => 'The gatherer';

  @override
  String get yearRecapProfileRassembleurTagline =>
      'The more, the merrier, the more gifts.';

  @override
  String get yearRecapProfileAmiFideleTitle => 'The loyal friend';

  @override
  String get yearRecapProfileAmiFideleTagline => 'They know who they are.';

  @override
  String get yearRecapProfileDernierMomentTitle => 'The last-minute one';

  @override
  String get yearRecapProfileDernierMomentTagline =>
      'I work better under pressure.';

  @override
  String get yearRecapProfileOrganiseTitle => 'The organised one';

  @override
  String get yearRecapProfileOrganiseTagline =>
      'Wrapping paper barely torn, list already up to date.';

  @override
  String get yearRecapProfileMinimalisteTitle => 'The minimalist';

  @override
  String get yearRecapProfileMinimalisteTagline => 'Few, but good.';

  @override
  String yearRecapReceivedShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count received',
      one: '1 received',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatPatient(int days, String wish) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 for $wish';
  }

  @override
  String yearRecapStatPatientShare(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days of waiting',
      one: '1 day of waiting',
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
      other: '$count wishes added',
      one: '1 wish added',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatRassembleur(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new friends',
      one: '1 new friend',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatAmiFidele(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gifts for the same person',
      one: '1 gift for the same person',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatDernierMoment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gifts booked at the last minute',
      one: '1 gift booked at the last minute',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatOrganise(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes ticked off on the big day',
      one: '1 wish ticked off on the big day',
    );
    return '$_temp0';
  }

  @override
  String priceConvertedApprox(String amount) {
    return 'about $amount';
  }

  @override
  String homeCardReceiptRequestOverline(String pseudo) {
    return 'From $pseudo';
  }

  @override
  String get homeCardReceiptRequestOverlineNoPseudo =>
      'A question about a gift';

  @override
  String homeCardReceiptRequestTitle(String pseudo, String wish) {
    return '$pseudo thinks they gave you $wish. Did you get it?';
  }

  @override
  String homeCardReceiptRequestTitleNoPseudo(String wish) {
    return 'Someone thinks they gave you $wish. Did you get it?';
  }

  @override
  String homeCardReceiptConfirmedTitle(String pseudo, String wish) {
    return '$pseudo received $wish';
  }

  @override
  String homeCardReceiptConfirmedTitleNoPseudo(String wish) {
    return '$wish was received';
  }

  @override
  String get homeCardReceiptConfirmedBody => 'Your gift got there safely.';

  @override
  String get receiptRequestAnswerReceived => 'Yes, received';

  @override
  String get receiptRequestAnswerNotYet => 'Not yet';

  @override
  String receiptRequestOwnerQuestion(String pseudo) {
    return '$pseudo thinks they gave you this wish. Did you get it?';
  }

  @override
  String get receiptRequestOwnerQuestionNoPseudo =>
      'Someone thinks they gave you this wish. Did you get it?';

  @override
  String receiptRequestAnswered(String pseudo) {
    return 'Noted, we\'ll let $pseudo know';
  }

  @override
  String get receiptRequestAnsweredNoPseudo => 'Noted';

  @override
  String get receiptRequestNoLongerWaiting =>
      'This request is no longer waiting for an answer';

  @override
  String get receiptRequestSendButton => 'Ask if it was received';

  @override
  String receiptSheetAskExplanation(String pseudo) {
    return '$pseudo will be able to confirm they received this gift. The request tells them it comes from you: if it is still a surprise, wait until you have given it.';
  }

  @override
  String get receiptSheetAskExplanationNoPseudo =>
      'The owner of the list will be able to confirm they received this gift. The request tells them it comes from you: if it is still a surprise, wait until you have given it.';

  @override
  String get receiptRequestSent => 'Request sent';

  @override
  String get receiptRequestCancelButton => 'Withdraw the request';

  @override
  String receiptRequestNotYetStatus(String pseudo) {
    return '$pseudo has not received it yet';
  }

  @override
  String get receiptRequestNotYetStatusNoPseudo => 'Not received yet';

  @override
  String receiptRequestAskAgainOn(String date) {
    return 'You can ask again from $date';
  }

  @override
  String get receiptRequestAskAgainButton => 'Ask again';

  @override
  String receiptRequestReceivedStatus(String pseudo) {
    return '$pseudo confirmed receiving it';
  }

  @override
  String get receiptRequestReceivedStatusNoPseudo => 'Receipt confirmed';

  @override
  String get receiptRequestAlreadyGiven =>
      'This gift is already marked as received';

  @override
  String get receiptRequestTooSoon => 'You can ask again in a few days';

  @override
  String get bookingAlreadyReceived =>
      'Your gift was received, your booking can no longer change';

  @override
  String receiptPillOwner(String pseudo) {
    return '$pseudo: did you get it?';
  }

  @override
  String get receiptPillOwnerGeneric => 'Did you get it?';

  @override
  String get receiptPillPending => 'Request sent';

  @override
  String get receiptPillNotYet => 'Not received yet';

  @override
  String receiptPillReceived(String pseudo) {
    return 'Received by $pseudo';
  }

  @override
  String get receiptPillReceivedNoPseudo => 'Received';

  @override
  String get receiptSheetTitle => 'Receipt confirmation';

  @override
  String get receiptSheetAskTitle => 'Did your gift arrive?';

  @override
  String get receiptSheetAskButton => 'Ask for a confirmation';

  @override
  String receiptSheetOwnerBody(String pseudo) {
    return 'We\'ll let $pseudo know your answer.';
  }

  @override
  String get receiptSheetOwnerBodyNoPseudo =>
      'We\'ll let the giver know your answer.';

  @override
  String receiptSheetRequestedOn(String date) {
    return 'Requested on $date';
  }

  @override
  String receiptSheetOnDate(String date) {
    return 'On $date';
  }

  @override
  String receiptSheetWaiting(String pseudo) {
    return '$pseudo hasn\'t answered yet';
  }

  @override
  String get receiptSheetWaitingNoPseudo => 'Waiting for an answer';

  @override
  String get bookedWishReceiptPending => 'Request sent';

  @override
  String get bookedWishReceiptNotYet => 'Not received yet';

  @override
  String get wishReceiptRequestBadge => 'Receipt confirmation requested';

  @override
  String get pushChannelFriendsName => 'Friends';

  @override
  String get pushChannelFriendsDescription => 'Friend requests and new friends';

  @override
  String get pushChannelFriendBirthdaysName => 'Birthdays';

  @override
  String get pushChannelFriendBirthdaysDescription =>
      'Your friends\' birthdays';

  @override
  String get pushChannelBookingsName => 'Bookings';

  @override
  String get pushChannelBookingsDescription =>
      'Bookings related to your wishes';

  @override
  String get pushChannelSharedListsName => 'Shared lists';

  @override
  String get pushChannelSharedListsDescription =>
      'Invitations and additions in shared lists';

  @override
  String get pushChannelReceiptRequestsName => 'Receipt confirmations';

  @override
  String get pushChannelReceiptRequestsDescription =>
      'Requests to confirm you received a gift';

  @override
  String get pushChannelRemindersName => 'Reminders';

  @override
  String get pushChannelRemindersDescription =>
      'Reminders so you don\'t forget a gift';

  @override
  String get pushAskTitle => 'Want a heads-up?';

  @override
  String pushAskFriendRequestSent(String pseudo) {
    return 'Wishy will let you know when $pseudo accepts your request.';
  }

  @override
  String get pushAskFriendRequestSentNoPseudo =>
      'Wishy will let you know when your request is accepted.';

  @override
  String get pushAskFriendRequestAccepted =>
      'Wishy will let you know when a friend\'s birthday is coming up.';

  @override
  String get pushAskWishBooked =>
      'Wishy will let you know if one of your gifts needs your attention, for example a confirmation that your gift was received.';

  @override
  String pushAskCollaboratorInvited(String pseudo) {
    return 'Wishy will let you know when $pseudo accepts your invitation.';
  }

  @override
  String get pushAskCollaboratorInvitedNoPseudo =>
      'Wishy will let you know when your friends accept your invitation.';

  @override
  String get pushAskInvitationAccepted =>
      'Wishy will let you know when someone adds a wish to this list.';

  @override
  String pushAskReceiptRequested(String pseudo) {
    return 'Wishy will let you know when $pseudo confirms receipt.';
  }

  @override
  String get pushAskReceiptRequestedNoPseudo =>
      'Wishy will let you know when the list owner confirms receipt.';

  @override
  String get pushAskActivate => 'Turn on';

  @override
  String get pushAskLater => 'Later';

  @override
  String get groupGiftOverTarget =>
      'This amount is more than what is left to raise.';

  @override
  String get groupGiftReceived => 'This gift has already been received.';

  @override
  String get groupGiftDisabled => 'This wish is no longer a group gift.';

  @override
  String get wishIsGroupGift => 'This wish has become a group gift.';

  @override
  String get wishHasBookings =>
      'This wish is already booked: it can\'t become a group gift.';

  @override
  String get groupGiftHasContributions =>
      'Friends are already chipping in: this wish stays a group gift.';

  @override
  String get groupGiftCurrencyLocked =>
      'Friends are already chipping in: the currency can no longer change.';

  @override
  String get groupGiftLabel => 'Group gift';

  @override
  String get groupGiftSwitchDescription =>
      'Your friends chip in an amount instead of booking it.';

  @override
  String get groupGiftSwitchNeedsPrice =>
      'Add a price: it\'s the target your friends will raise.';

  @override
  String get groupGiftFormHelp =>
      'The price becomes the target. Wishy collects no money: add the link to your pot if you have one.';

  @override
  String get groupGiftPotUrlLabel => 'Pot link (optional)';

  @override
  String get groupGiftLockedByContributions =>
      'Friends are already chipping in: this wish stays a group gift, in this currency.';

  @override
  String get groupGiftNeedsPrice =>
      'A group gift needs a price: it\'s the target to reach.';

  @override
  String groupGiftCardProgress(String percent, String target) {
    return '$percent of $target';
  }

  @override
  String get unknownUser => 'Unknown user';

  @override
  String get groupGiftContribute => 'Chip in';

  @override
  String get groupGiftModify => 'Change my contribution';

  @override
  String get groupGiftWithdraw => 'Withdraw my contribution';

  @override
  String get groupGiftWithdrawDialogTitle => 'Withdraw your contribution';

  @override
  String get groupGiftWithdrawDialogExplanation =>
      'Are you sure you want to withdraw your contribution to this group gift?';

  @override
  String get groupGiftContributionSaved => 'Your contribution is saved.';

  @override
  String get groupGiftContributionWithdrawn =>
      'Your contribution is withdrawn.';

  @override
  String get groupGiftOpenPot => 'Open the pot';

  @override
  String get groupGiftProgressHidden =>
      'Your friends can chip in an amount. The progress stays a surprise.';

  @override
  String groupGiftRaised(String raised, String target) {
    return '$raised raised of $target';
  }

  @override
  String groupGiftRemaining(String amount) {
    return '$amount to go';
  }

  @override
  String get groupGiftComplete => 'Target reached';

  @override
  String groupGiftMyContribution(String amount) {
    return 'Your contribution: $amount';
  }

  @override
  String groupGiftNamesAnd(String names, String last) {
    return '$names and $last';
  }

  @override
  String groupGiftNamesAndOthers(String names, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count others',
      one: '1 other',
    );
    return '$names and $_temp0';
  }

  @override
  String groupGiftAmountOverRemaining(String amount) {
    return '$amount is left to raise.';
  }

  @override
  String groupGiftTheRest(String amount) {
    return 'The rest · $amount';
  }

  @override
  String get groupGiftNoMoneyReminder =>
      'Wishy collects no money: you pay the organiser or the pot yourself.';

  @override
  String homeCardContributionReminderTitle(String wish) {
    return 'You\'re chipping in for $wish';
  }

  @override
  String homeCardRemovedContributionTitle(String pseudo, String wish) {
    return '$pseudo removed $wish, which you were chipping in for';
  }

  @override
  String get homeCardRemovedContributionTitleNoPseudo =>
      'A group gift you were chipping in for was removed';

  @override
  String get homeCardRemovedContributionBody =>
      'If you already paid your share, check with the organiser. If not, their list has other ideas.';

  @override
  String get homeCardRemovedContributionBodyNoList =>
      'If you already paid your share, check with the organiser.';

  @override
  String get groupGiftCurrencyChanged =>
      'The currency of this wish has just changed. Check the amount and try again.';
}
