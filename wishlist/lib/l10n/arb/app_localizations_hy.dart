// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Armenian (`hy`).
class AppLocalizationsHy extends AppLocalizations {
  AppLocalizationsHy([String locale = 'hy']) : super(locale);

  @override
  String get appTitle => 'Wishy';

  @override
  String get emailField => 'Էլ. փոստ';

  @override
  String get validEmailError => 'Մուտքագրիր վավեր էլ. հասցե';

  @override
  String get passwordField => 'Գաղտնաբառ';

  @override
  String get passwordRequirementMinLength => 'Առնվազն 8 նիշ';

  @override
  String get passwordRequirementUppercase => 'Առնվազն մեկ մեծատառ';

  @override
  String get passwordRequirementLowercase => 'Առնվազն մեկ փոքրատառ';

  @override
  String get passwordRequirementNumber => 'Առնվազն մեկ թվանշան';

  @override
  String get passwordRequirementSpecialChar =>
      'Առնվազն մեկ հատուկ նշան (- _ ! ? @, և այլն)';

  @override
  String get passwordSecurityError =>
      'Գաղտնաբառը չի բավարարում անվտանգության բոլոր պահանջներին';

  @override
  String get signIn => 'Մուտք գործել';

  @override
  String get signUp => 'Գրանցվել';

  @override
  String get dontHaveAccount => 'Հաշիվ չունե՞ս\nՍտեղծի՛ր նորը';

  @override
  String get haveAccount => 'Արդեն հաշիվ ունե՞ս\nՄուտք գործի՛ր';

  @override
  String get socialSignInSeparator => 'կամ';

  @override
  String get continueWithGoogle => 'Շարունակել Google-ով';

  @override
  String get continueWithApple => 'Շարունակել Apple-ով';

  @override
  String get googleSignInSafariUnavailable =>
      'Google-ով մուտքի համար Safari է պետք։ Օգտագործիր էլ. փոստդ կամ Apple-ը։';

  @override
  String get googleSignInNoAccount =>
      'Google-ով մուտքը չհաջողվեց։ Ավելացրու Google հաշիվ հեռախոսում կամ օգտագործիր էլ. փոստդ։';

  @override
  String get invalidLoginCredentials => 'Մուտքի տվյալները սխալ են';

  @override
  String get userAlreadyRegistered => 'Այս էլ. հասցեն արդեն գրանցված է';

  @override
  String get emailNotConfirmed =>
      'Էլ. հասցեդ դեռ հաստատված չէ։ Բացիր մեր ուղարկած հղումը, ապա նորից մուտք գործիր։';

  @override
  String get genericError => 'Սխալ առաջացավ, փորձիր նորից։';

  @override
  String get inputTooLong => 'Տեքստը չափազանց երկար է։';

  @override
  String get wishReceivedByOthers =>
      'Այս ցանկությունը ստացել են նաև ուրիշները, այն կմնա քո ստացածների մեջ։';

  @override
  String get wishOverbooked =>
      'Այս ցանկությունը հենց նոր ամրագրեց մեկ ուրիշը։ Թարմացրու էջը և նորից փորձիր։';

  @override
  String get wishQuantityBelowBooked =>
      'Քանակը նվազեցնել հնարավոր չէ, քանի որ այս ցանկության մի մասն արդեն ամրագրված է։';

  @override
  String get networkError => 'Կապի խնդիր։ Ստուգիր ցանցը և նորից փորձիր։';

  @override
  String get networkErrorTitle => 'Կապի խնդիր';

  @override
  String get networkErrorDescription =>
      'Կարծես ինտերնետ կապ չկա, կամ այն շատ դանդաղ է։ Ստուգիր Wi-Fi-ը կամ բջջային ինտերնետը, ապա նորից փորձիր։';

  @override
  String get loadingErrorTitle => 'Չհաջողվեց բեռնել այս էջը';

  @override
  String get loadingErrorDescription =>
      'Խնդիրը, հավանաբար, մեր կողմում է։ Փորձիր մի քիչ ուշ։';

  @override
  String get retryButton => 'Նորից փորձել';

  @override
  String get updateRequiredTitle => 'Թարմացումը պարտադիր է';

  @override
  String get updateRequiredDescription =>
      'Wishy-ի այս տարբերակն այլևս չի աջակցվում։ Թարմացրու հավելվածը՝ շարունակելու համար։';

  @override
  String get updateRequiredNoLinkIosDescription =>
      'Wishy-ի այս տարբերակն այլևս չի աջակցվում։ Թարմացրու հավելվածը TestFlight-ից՝ շարունակելու համար։';

  @override
  String get updateRequiredNoLinkAndroidDescription =>
      'Wishy-ի այս տարբերակն այլևս չի աջակցվում։ Թարմացրու հավելվածը Play Store-ից՝ շարունակելու համար։';

  @override
  String get updateAvailableTitle => 'Նոր տարբերակ կա';

  @override
  String get updateAvailableMessage =>
      'Թարմացրու Wishy-ն՝ վերջին բարելավումները ստանալու համար։';

  @override
  String get updateAvailableNoLinkIosMessage =>
      'Թարմացրու Wishy-ն TestFlight-ից՝ վերջին բարելավումները ստանալու համար։';

  @override
  String get updateAvailableNoLinkAndroidMessage =>
      'Թարմացրու Wishy-ն Play Store-ից՝ վերջին բարելավումները ստանալու համար։';

  @override
  String get updateButton => 'Թարմացնել';

  @override
  String get updateLaterButton => 'Ավելի ուշ';

  @override
  String get updateReadyMessage => 'Թարմացումը պատրաստ է';

  @override
  String get updateRestartButton => 'Վերագործարկել';

  @override
  String get updateDownloadFailedMessage => 'Թարմացման ներբեռնումը ձախողվեց';

  @override
  String get updateOpenStoreButton => 'Բացել Play Store-ը';

  @override
  String get pseudoField => 'Մականուն';

  @override
  String get validPseudoError => 'Մականունը չի կարող դատարկ լինել';

  @override
  String get pseudoAlreadyExists => 'Այս մականունն արդեն զբաղված է';

  @override
  String get savePseudo => 'Պահպանել';

  @override
  String get pseudoStepTitle => 'Ընտրիր մականունդ';

  @override
  String get pseudoStepExplanation => 'Այս անունը կտեսնեն ընկերներդ Wishy-ում։';

  @override
  String get pseudoStepSignOut => 'Դուրս գալ';

  @override
  String get bookedWishesScreenTitle => 'Ամրագրումներ';

  @override
  String get bookedWishesEmptyTitle => 'Ամրագրումներ չկան';

  @override
  String get bookedWishesEmptyCallToAction => 'Դիտիր ընկերներիդ ցուցակները';

  @override
  String get settingsScreenTitle => 'Կարգավորումներ';

  @override
  String get settingsScreenEmail => 'Էլ. փոստ';

  @override
  String get settingsScreenEmailModify => 'Փոխել';

  @override
  String get settingsScreenDisconnect => 'Դուրս գալ';

  @override
  String get settingsScreenDisconnectDialogTitle => 'Դուրս գալ';

  @override
  String get settingsScreenDisconnectDialogExplanation =>
      'Համոզվա՞ծ ես, որ ուզում ես դուրս գալ։';

  @override
  String get settingsScreenPasswordModify => 'Փոխել գաղտնաբառս';

  @override
  String get changePasswordScreenTitle => 'Գաղտնաբառ';

  @override
  String get oldPasswordField => 'Հին գաղտնաբառ';

  @override
  String get newPasswordField => 'Նոր գաղտնաբառ';

  @override
  String get confirmNewPasswordField => 'Կրկնել նոր գաղտնաբառը';

  @override
  String get passwordsDoNotMatch => 'Գաղտնաբառերը չեն համընկնում';

  @override
  String get oldPasswordIncorrect => 'Հին գաղտնաբառը սխալ է։';

  @override
  String get changePasswordConfirm => 'Փոխել';

  @override
  String get newPasswordShouldBeDifferent =>
      'Նոր գաղտնաբառը պետք է տարբերվի հնից։';

  @override
  String get passwordTooWeak => 'Այս գաղտնաբառը շատ թույլ է, ընտրիր ուրիշը։';

  @override
  String get reauthenticationNeeded =>
      'Աշխատաշրջանի ժամկետն անցել է, սկսիր նորից։';

  @override
  String get changePseudoScreenTitle => 'Մականուն';

  @override
  String get newPseudoField => 'Նոր մականուն';

  @override
  String get changePseudoConfirm => 'Փոխել';

  @override
  String get changePseudoSuccess => 'Մականունը փոխվեց։';

  @override
  String get editProfileScreenTitle => 'Խմբագրել պրոֆիլը';

  @override
  String get editProfilePseudo => 'Մականուն';

  @override
  String get editProfileBirthday => 'Ծննդյան օր';

  @override
  String get editProfileBirthdayNotSet => 'Նշված չէ';

  @override
  String get editProfileFriendName => 'Անձնական անուն';

  @override
  String get editProfileFriendNameNotSet => 'Նշված չէ';

  @override
  String get editProfilePrivacy =>
      'Ծննդյան օրդ և անձնական անունդ տեսնում են միայն ընկերներդ։ Մականունդ և լուսանկարդ տեսանելի են բոլորին։';

  @override
  String get changeBirthdayScreenTitle => 'Ծննդյան օր';

  @override
  String get changeBirthdayExplanation => 'Այն կտեսնեն միայն ընկերներդ։';

  @override
  String get changeBirthdayConfirm => 'Պահպանել';

  @override
  String get changeBirthdayRemove => 'Ջնջել ծննդյան օրս';

  @override
  String get changeBirthdaySuccess => 'Ծննդյան օրը պահպանվեց։';

  @override
  String get changeBirthdayRemoved => 'Ծննդյան օրը ջնջվեց։';

  @override
  String get changeFriendNameScreenTitle => 'Անձնական անուն';

  @override
  String get changeFriendNameExplanation =>
      'Միայն ընկերներդ քեզ կտեսնեն այս անունով՝ մականվանդ փոխարեն։';

  @override
  String get friendNameField => 'Անձնական անուն';

  @override
  String get friendNameRequired => 'Գրիր այն անունը, որը կտեսնեն ընկերներդ';

  @override
  String get friendNameInvalid =>
      'Այս անունը վավեր չէ․ ստուգիր դրա երկարությունը և նշանները';

  @override
  String get friendNameTooLong => 'Այս անունը շատ երկար է';

  @override
  String get changeFriendNameConfirm => 'Պահպանել';

  @override
  String get changeFriendNameRemove => 'Ջնջել այս անունը';

  @override
  String get changeFriendNameSuccess => 'Անձնական անունը պահպանվեց։';

  @override
  String get changeFriendNameRemoved =>
      'Անունը ջնջվեց․ ընկերներդ կտեսնեն մականունդ';

  @override
  String get birthdayStepTitle => 'Ե՞րբ է քո ծննդյան օրը';

  @override
  String get birthdayStepExplanation => 'Այն կտեսնեն միայն ընկերներդ։';

  @override
  String get birthdayStepLater => 'Ավելի ուշ';

  @override
  String friendBirthdayBadge(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օրից',
      one: 'վաղը',
      zero: 'այսօր',
    );
    return '$_temp0';
  }

  @override
  String friendBirthdayWithCountdown(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օրից',
      one: 'վաղը',
      zero: 'այսօ՜ր',
    );
    return '$date · $_temp0';
  }

  @override
  String friendDetailsBirthdayLine(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օրից',
      one: 'վաղը',
      zero: 'այսօ՜ր',
    );
    return '$date · $_temp0';
  }

  @override
  String get changePasswordSuccess => 'Գաղտնաբառը փոխվեց։';

  @override
  String get settingsScreenDeleteAccount => 'Ջնջել հաշիվս';

  @override
  String get settingsScreenDeleteAccountDialogTitle => 'Ջնջել հաշիվս';

  @override
  String get settingsScreenDeleteAccountDialogExplanation =>
      'Համոզվա՞ծ ես, որ ուզում ես ջնջել հաշիվդ։ Այս գործողությունը հետ շրջել հնարավոր չէ, և քո բոլոր տվյալները ընդմիշտ կջնջվեն։';

  @override
  String get deleteAccountSuccess => 'Հաշիվը ջնջվեց։';

  @override
  String get confirmDialogConfirmButtonLabel => 'Լավ';

  @override
  String get noWishlist => 'Ցուցակներ չկան';

  @override
  String get createButton => 'Ստեղծել';

  @override
  String get createWishlist => 'Ստեղծել ցուցակ';

  @override
  String get name => 'Անուն';

  @override
  String get cancelButton => 'Չեղարկել';

  @override
  String get closeDialog => 'Փակել պատուհանը';

  @override
  String get fiendsScreenTitle => 'Ընկերներ';

  @override
  String get noFriend => 'Ընկերներ չկան';

  @override
  String get addButton => 'Ավելացնել';

  @override
  String get emailOrPseudoHint => 'Էլ. փոստ կամ մականուն';

  @override
  String get noUserFound => 'Օգտատեր չի գտնվել';

  @override
  String get friendDetailsRemove => 'Հեռացնել';

  @override
  String get removeFriendConfirmation =>
      'Համոզվա՞ծ ես, որ ուզում ես հեռացնել այս ընկերոջը։';

  @override
  String get removeFriendSuccess => 'Ընկերը հեռացվեց։';

  @override
  String numberOfWishlists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ցուցակ',
    );
    return '$_temp0';
  }

  @override
  String numberOfWishs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ցանկություն',
    );
    return '$_temp0';
  }

  @override
  String get friendDetailsMutualFriendsTitle => 'Ընդհանուր ընկերներ';

  @override
  String get friendDetailsNoMutualFriends => 'Ընդհանուր ընկերներ չկան';

  @override
  String get seeAll => 'Տեսնել բոլորը';

  @override
  String get hide => 'Թաքցնել';

  @override
  String get friendDetailsWishlistsTitle => 'Հանրային ցուցակներ';

  @override
  String get wishlistsScreenTitle => 'Ցուցակներ';

  @override
  String get wishlistStatusPending => 'Սպասման մեջ';

  @override
  String get wishlistStatusBooked => 'Ամրագրված';

  @override
  String get wishlistSearchHint => 'Փնտրել ցանկություն...';

  @override
  String get bookedWishesSearchHint => 'Ըստ ցանկության կամ մականվան...';

  @override
  String get wishlistNoWish => 'Ցանկություններ չկան';

  @override
  String get wishlistNoWishBooked => 'Ամրագրված ցանկություններ չկան';

  @override
  String get wishlistNoWishBookedDisplayed =>
      'Ընտրել ես չցուցադրել ամրագրված ցանկությունները';

  @override
  String get wishlistAddWish => 'Ավելացնել ցանկություն';

  @override
  String get createWishBottomSheetTitle => 'Նոր ցանկություն';

  @override
  String get createWishSuccess => 'Ցանկությունը ստեղծվեց։';

  @override
  String get editWishBottomSheetTitle => 'Խմբագրել ցանկությունը';

  @override
  String get deleteWish => 'Ջնջել ցանկությունը';

  @override
  String get deleteWishConfirmationMessage =>
      'Համոզվա՞ծ ես, որ ուզում ես ջնջել այս ցանկությունը։';

  @override
  String get deleteWishSuccess => 'Ցանկությունը ջնջվեց։';

  @override
  String get editButton => 'Խմբագրել';

  @override
  String get wishNameLabel => 'Անուն';

  @override
  String get settingsCurrency => 'Արժույթ';

  @override
  String get settingsLanguage => 'Լեզու';

  @override
  String get settingsLanguagePhone => 'Հեռախոսի լեզուն';

  @override
  String get languagePickerTitle => 'Հավելվածի լեզուն';

  @override
  String get currencyPickerTitle => 'Արժույթ';

  @override
  String get currencyPickerSearchHint => 'Փնտրել արժույթ';

  @override
  String get currencyPickerAllCurrencies => 'Բոլոր արժույթները';

  @override
  String get currencyPickerChangeTooltip => 'Փոխել արժույթը';

  @override
  String get wishPriceLabel => 'Գին';

  @override
  String get wishQuantityLabel => 'Քանակ';

  @override
  String get wishLinkLabel => 'Հղում';

  @override
  String get wishDescriptionLabel => 'Նկարագրություն';

  @override
  String get wishImageLabel => 'Ցանկության նկարը';

  @override
  String get uploadImage => 'Վերբեռնել նկար';

  @override
  String get wishNameError => 'Ցանկության անունը պարտադիր է';

  @override
  String get notNullError => 'Այս դաշտը պարտադիր է';

  @override
  String get invalidNumber => 'Անվավեր թիվ';

  @override
  String numberRangeError(Object max, Object min) {
    return 'Մուտքագրիր թիվ $min-ից մինչև $max';
  }

  @override
  String get openLink => 'Բացել հղումը';

  @override
  String get paste => 'Տեղադրել';

  @override
  String get linkNotValid => 'Հղումը վավեր չէ։';

  @override
  String get wishLinkTooLong =>
      'Հղումը չափազանց երկար է (առավելագույնը 2048 նիշ)։';

  @override
  String get iWantToGiveIt => 'Ուզում եմ նվիրել';

  @override
  String get addToFavourites => 'Ավելացնել ընտրանուն';

  @override
  String get removeFromFavourites => 'Հեռացնել ընտրանուց';

  @override
  String get cancelBooking => 'Չեղարկել ամրագրումս';

  @override
  String get modifyBooking => 'Փոխել ամրագրումս';

  @override
  String get modifyCompletedQuantity => 'Փոխել ստացված քանակը';

  @override
  String get completedWishOptions => 'Ցանկության ընտրանքներ';

  @override
  String get modifyCompletionDate => 'Փոխել կատարման ամսաթիվը';

  @override
  String get cancelBookingDialogTitle => 'Չեղարկել ամրագրումը';

  @override
  String get cancelBookingDialogExplanation =>
      'Համոզվա՞ծ ես, որ ուզում ես չեղարկել այս ամրագրումը։';

  @override
  String get noDescription => 'Նկարագրություն չկա';

  @override
  String get save => 'Պահպանել';

  @override
  String get updateSuccess => 'Փոփոխությունները պահպանվեցին։';

  @override
  String get deleteWishlist => 'Ջնջել ցուցակս';

  @override
  String get deleteWishlistConfirmation =>
      'Համոզվա՞ծ ես, որ ուզում ես ջնջել այս ցուցակը։';

  @override
  String get deleteWishlistWishesWarning =>
      'Չկատարված ցանկությունները կջնջվեն։ Կատարվածները կմնան քո պատմության մեջ։';

  @override
  String get deleteWishlistSuccess => 'Ցուցակը ջնջվեց։';

  @override
  String get leaveWishlist => 'Լքել ցուցակը';

  @override
  String get leaveWishlistConfirmation =>
      'Այլևս չես տեսնի այս ցուցակը, եթե քեզ նորից չհրավիրեն։ Քո ավելացրած ցանկությունները կմնան ցուցակում, իսկ ստացածներդ կմնան քեզ մոտ։';

  @override
  String get leaveWishlistSuccess => 'Լքեցիր ցուցակը';

  @override
  String get deleteCollaborativeWishlistWarning =>
      'Այն կջնջվի նաև մյուս անդամների համար։';

  @override
  String get collaborativeWishlistOwnerSettings =>
      'Տեսանելիությունը և ամրագրումները կարգավորում է ցուցակի սեփականատերը։';

  @override
  String get receivedOnCollaborativeWishlist => 'Ստացվել է համատեղ ցուցակում';

  @override
  String get wishlistMembers => 'Անդամներ';

  @override
  String cancelInvitationConfirmation(String pseudo) {
    return '$pseudo-ն այլևս չի ստանա այս հրավերը։';
  }

  @override
  String get wishlistPrivateCollaborativeDescription =>
      'Այն տեսնում են միայն անդամները։ Հղումով կիսվելն անջատված է։';

  @override
  String get seeBookedWishesAllMembersNote =>
      'Այս կարգավորումը գործում է բոլոր անդամների համար։';

  @override
  String sharedWishlistCreated(String pseudo) {
    return 'Ցուցակը ստեղծվեց, հրավերն ուղարկվեց $pseudo-ին';
  }

  @override
  String get sharedWishlistInviteFailed =>
      'Ցուցակը ստեղծվեց, բայց հրավերը չուղարկվեց։ Կարող ես հրավիրել նրա կարգավորումներից։';

  @override
  String get friendsLoadError => 'Չհաջողվեց բեռնել ընկերներիդ։';

  @override
  String get wishlistOwnerRole => 'Սեփականատեր';

  @override
  String get invitationPending => 'Հրավերն ուղարկված է';

  @override
  String get inviteFriends => 'Հրավիրել ընկերների';

  @override
  String get inviteButton => 'Հրավիրել';

  @override
  String get noFriendToInvite =>
      'Բոլոր ընկերներդ արդեն անդամ են կամ հրավիրված են։';

  @override
  String get inviteFriendsSuccess => 'Հրավերներն ուղարկվեցին';

  @override
  String get removeMember => 'Հեռացնել ցուցակից';

  @override
  String removeMemberConfirmation(String pseudo) {
    return '$pseudo-ն այլևս չի տեսնի այս ցուցակը։ $pseudo-ի ավելացրած ցանկությունները կմնան ցուցակում։';
  }

  @override
  String get cancelInvitation => 'Չեղարկել հրավերը';

  @override
  String get homeCardPushOverline => 'Ծանուցումներ';

  @override
  String get homeCardPushTitle => 'Միացրու ծանուցումները, որ ոչինչ բաց չթողնես';

  @override
  String homeCardPushTitleFriend(String pseudo) {
    return 'Միացրու ծանուցումները, որ չբաց թողնես $pseudo-ի ծննդյան օրը';
  }

  @override
  String get homeCardPushAction => 'Միացնել';

  @override
  String get homeCardInvitationOverline => 'Համատեղ ցուցակ';

  @override
  String wishlistInvitationMessage(String ownerPseudo, String wishlistName) {
    return '$ownerPseudo-ն քեզ հրավիրում է միանալու «$wishlistName» ցուցակին';
  }

  @override
  String get acceptInvitation => 'Միանալ';

  @override
  String get declineInvitation => 'Մերժել';

  @override
  String get invitationNoLongerValid => 'Այս հրավերն այլևս վավեր չէ';

  @override
  String get invitationAccepted => 'Միացար ցուցակին';

  @override
  String get createSharedWishlist => 'Ստեղծել համատեղ ցուցակ';

  @override
  String createSharedWishlistTitle(String pseudo) {
    return 'Համատեղ ցուցակ $pseudo-ի հետ';
  }

  @override
  String wishAddedBy(String pseudo) {
    return 'Ավելացրել է $pseudo-ն';
  }

  @override
  String get collaborativeWishlistLabel => 'Համատեղ ցուցակ';

  @override
  String get wishlistDeleted => 'Այս ցուցակը ջնջվել է';

  @override
  String get wishlistNoLongerAvailable => 'Այս ցուցակն այլևս հասանելի չէ';

  @override
  String get wishUnavailable => 'Այս ցանկությունն այլևս հասանելի չէ';

  @override
  String get sortWishs => 'Դասավորել ցանկությունները';

  @override
  String get sortByFavorite => 'Ըստ ընտրանու';

  @override
  String get sortByAlphabetical => 'Այբբենական կարգով';

  @override
  String get sortByPrice => 'Ըստ գնի';

  @override
  String get sortByDate => 'Ըստ ստեղծման ամսաթվի';

  @override
  String get sortByCompletedAt => 'Ըստ կատարման ամսաթվի';

  @override
  String get sortByBookingCount => 'Ըստ ամրագրումների քանակի';

  @override
  String get selectQuantityToGive => 'Քանի՞ հատ ես ուզում նվիրել';

  @override
  String get selectQuantityToComplete => 'Քանի՞ հատ ես ստացել';

  @override
  String get wishReservedSuccess => 'Ցանկությունն ամրագրվեց։';

  @override
  String quantityCannotBeLowerThanBooked(Object bookedQuantity) {
    return 'Քանակը չի կարող $bookedQuantity-ից պակաս լինել (արդեն ամրագրված քանակը)';
  }

  @override
  String get deleteSelectedWishes => 'Ջնջել ցանկությունները';

  @override
  String get deleteSelectedWishConfirmation =>
      'Համոզվա՞ծ ես, որ ուզում ես ջնջել այս ցանկությունը։';

  @override
  String deleteSelectedWishesConfirmation(int count) {
    return 'Համոզվա՞ծ ես, որ ուզում ես ջնջել այս $count ցանկությունները։';
  }

  @override
  String wishesDeleted(int count) {
    return '$count ցանկություն ջնջվեց։';
  }

  @override
  String get moveWishes => 'Տեղափոխել ցանկությունները';

  @override
  String get moveButton => 'Տեղափոխել';

  @override
  String get reintegrateWish => 'Վերականգնել ցանկությունը';

  @override
  String get reintegrateWishExplanation =>
      'Այն ցուցակը, որից եկել էր այս ցանկությունը, ջնջվել է։ Ընտրիր ցուցակը, որտեղ ուզում ես վերականգնել այն։';

  @override
  String get reintegrateButton => 'Վերականգնել';

  @override
  String get selectWishlist => 'Ընտրիր ցուցակ';

  @override
  String selectDestinationWishlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'այս $count ցանկությունները',
      one: 'այս ցանկությունը',
    );
    return 'Ընտրիր ցուցակը, ուր ուզում ես տեղափոխել $_temp0';
  }

  @override
  String get noOtherWishlistsAvailable => 'Այլ ցուցակներ չկան';

  @override
  String get addToMyWishes => 'Ավելացնել իմ ցանկություններին';

  @override
  String get duplicateWish => 'Կրկնօրինակել ցանկությունը';

  @override
  String get copyWishDescription =>
      'Ընտրիր ցուցակը, որտեղ ուզում ես ավելացնել այս ցանկությունը։ Պահպանելուց առաջ կարող ես այն փոփոխել։';

  @override
  String get noWishlistToCopyTo =>
      'Չունես ցուցակ, որտեղ կարող ես ավելացնել այս ցանկությունը';

  @override
  String wishCopiedTo(String wishlist) {
    return 'Ցանկությունն ավելացվեց «$wishlist» ցուցակին։';
  }

  @override
  String get closeButton => 'Փակել';

  @override
  String get errorLoadingWishlists => 'Չհաջողվեց բեռնել ցուցակները';

  @override
  String wishesMoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ցանկություն տեղափոխվեց։',
      one: 'Ցանկությունը տեղափոխվեց։',
    );
    return '$_temp0';
  }

  @override
  String get avatarOptions => 'Փոխել լուսանկարը';

  @override
  String get chooseFromGallery => 'Ընտրել պատկերասրահից';

  @override
  String get takePhoto => 'Լուսանկարել';

  @override
  String get imageOptions => 'Նկարի վերբեռնում';

  @override
  String get cropImageTitle => 'Կտրել նկարը';

  @override
  String get cropImageCancel => 'Չեղարկել';

  @override
  String get cropImageValidate => 'Հաստատել';

  @override
  String get removeImage => 'Ջնջել նկարը';

  @override
  String get removeImageConfirmation =>
      'Համոզվա՞ծ ես, որ ուզում ես ջնջել այս նկարը։';

  @override
  String get avatarLoadError => 'Չհաջողվեց բեռնել նկարը';

  @override
  String get forgotPasswordButton => 'Մոռացե՞լ ես գաղտնաբառը';

  @override
  String get forgotPasswordTitle => 'Մոռացված գաղտնաբառ';

  @override
  String get forgotPasswordDescription =>
      'Մուտքագրիր էլ. հասցեդ, և մենք կուղարկենք գաղտնաբառի վերականգնման հղումը։';

  @override
  String get forgotPasswordSendButton => 'Ուղարկել';

  @override
  String get forgotPasswordEmailSent =>
      'Գաղտնաբառի վերականգնման նամակն ուղարկված է։';

  @override
  String get resetPasswordTitle => 'Գաղտնաբառի վերականգնում';

  @override
  String get resetPasswordDescription => 'Մուտքագրիր նոր գաղտնաբառդ։';

  @override
  String get resetPasswordConfirm => 'Վերականգնել';

  @override
  String get resetPasswordSuccess =>
      'Գաղտնաբառը վերականգնվեց։ Մուտք գործիր նոր գաղտնաբառով։';

  @override
  String get resetPasswordLinkExpired =>
      'Վերականգնման հղման ժամկետն անցել է։ Խնդրիր նորը։';

  @override
  String get settingsSignedInAs => 'Մուտք ես գործել որպես';

  @override
  String get settingsGeneral => 'Ընդհանուր';

  @override
  String get settingsAbout => 'Հավելվածի մասին';

  @override
  String get settingsTermsOfUse => 'Օգտագործման պայմաններ';

  @override
  String get settingsPrivacyPolicy => 'Գաղտնիության քաղաքականություն';

  @override
  String get settingsPrivacy => 'Գաղտնիություն';

  @override
  String get settingsCrashReports => 'Ուղարկել սխալների հաշվետվություններ';

  @override
  String get settingsCrashReportsDescription =>
      'Երբ հավելվածը խափանվում է կամ սխալ է տալիս, տեխնիկական մանրամասներն ուղարկվում են մեզ, որպեսզի կարողանանք շտկել խնդիրը։';

  @override
  String get completedWishesScreenTitle => 'Կատարված ցանկություններ';

  @override
  String get completedWishesEmptyTitle => 'Կատարված ցանկություններ չկան';

  @override
  String get markWishAsCompleted => 'Նշել որպես կատարված';

  @override
  String get unmarkWishAsCompleted => 'Հանել կատարվածներից';

  @override
  String get unmarkWishConfirmTitle => 'Հանել կատարվածներից';

  @override
  String unmarkWishConfirmMessage(String wishlistName) {
    return 'Այս ցանկությունը նորից տեսանելի կլինի «$wishlistName» ցուցակում։';
  }

  @override
  String get unmarkWishArchivedConfirmMessage =>
      'Ընտրիր ցուցակը, որտեղ կվերականգնվի այս ցանկությունը։';

  @override
  String get deletedWishlist => 'Ջնջված ցուցակ';

  @override
  String get friendCompletedWishesTitle => 'Կատարված ցանկություններ';

  @override
  String get seeAllCompletedWishes => 'Տեսնել բոլորը';

  @override
  String completionDateDialogTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ե՞րբ ես դրանք ստացել',
      one: 'Ե՞րբ ես այն ստացել',
    );
    return '$_temp0';
  }

  @override
  String completionDateDialogExplanation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ընտրիր այն օրը, երբ այս $count ցանկությունները քեզ նվիրեցին։',
      one: 'Ընտրիր այն օրը, երբ այս ցանկությունը քեզ նվիրեցին։',
    );
    return '$_temp0';
  }

  @override
  String get completeButton => 'Նշել կատարված';

  @override
  String get continueButton => 'Շարունակել';

  @override
  String wishesCompletedSnackBar(int count) {
    return 'Ավելացվեց կատարված ցանկություններիդ մեջ։';
  }

  @override
  String get snackBarSeeAction => 'Տեսնել';

  @override
  String get relativeDateToday => 'Այսօր';

  @override
  String get relativeDateYesterday => 'Երեկ';

  @override
  String relativeDateDaysAgo(int count) {
    return '$count օր առաջ';
  }

  @override
  String relativeDateWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count շաբաթ առաջ',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesTabToGive => 'Նվիրելու';

  @override
  String get bookedWishesTabGiven => 'Նվիրված';

  @override
  String bookedWishesToGiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նվիրելու',
    );
    return '$_temp0';
  }

  @override
  String bookedWishesGivenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նվիրված',
    );
    return '$_temp0';
  }

  @override
  String get bookedWishesNothingToGive =>
      'Նվիրելու ոչինչ չի մնացել, ամեն ինչ արդեն ստացվել է';

  @override
  String get bookedWishesNothingGiven =>
      'Այստեղ կերևան քո ամրագրած ցանկությունները, որոնք ընկերներդ արդեն ստացել են';

  @override
  String bookedWishReceivedOn(String date) {
    return 'Ստացվել է $date';
  }

  @override
  String wishlistSelectionCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ընտրված',
    );
    return '$_temp0';
  }

  @override
  String wishlistSelectionCount(int count) {
    return '$count ընտրված';
  }

  @override
  String get wishlistSelectAll => 'Ընտրել բոլորը';

  @override
  String get wishlistExitSelection => 'Դուրս գալ ընտրությունից';

  @override
  String get wishlistSelectionComplete => 'Նշել կատարված';

  @override
  String get wishlistSelectionMove => 'Տեղափոխել';

  @override
  String get wishlistSelectionDelete => 'Ջնջել';

  @override
  String get wishlistSettingsTitle => 'Կարգավորումներ';

  @override
  String get wishlistNameLabel => 'Ցուցակի անունը';

  @override
  String get wishlistNameRequired => 'Անուն տուր ցուցակիդ';

  @override
  String get wishlistColorLabel => 'Գույն';

  @override
  String get colorBlue => 'Կապույտ';

  @override
  String get colorPurple => 'Մանուշակագույն';

  @override
  String get colorYellow => 'Դեղին';

  @override
  String get colorGreen => 'Կանաչ';

  @override
  String get colorChristmas => 'Սուրբ Ծնունդ';

  @override
  String get publicWishlistLabel => 'Հանրային ցուցակ';

  @override
  String get wishlistPublicDescription =>
      'Մտերիմներդ կարող են տեսնել այն, իսկ դու կարող ես կիսվել հղումով։';

  @override
  String get wishlistPrivateDescription =>
      'Այն տեսնում ես միայն դու։ Հղումով կիսվելն անջատված է։';

  @override
  String get seeBookedWishesLabel => 'Տեսնել, թե ինչն է ամրագրված';

  @override
  String get seeBookedWishesOnDescription =>
      'Տեսնում ես, թե որ ցանկություններն են ամրագրված։ Մնաս բարո՜վ, անակնկալ։';

  @override
  String get seeBookedWishesOffDescription =>
      'Չգիտես, թե ինչն է ամրագրված, ու անակնկալը մնում է անակնկալ։';

  @override
  String get deleteButton => 'Ջնջել';

  @override
  String get unsavedChangesTitle => 'Դուրս գա՞լ առանց պահպանելու';

  @override
  String get unsavedChangesMessage => 'Փոփոխությունները կկորչեն։';

  @override
  String get unsavedChangesLeave => 'Դուրս գալ առանց պահպանելու';

  @override
  String get unsavedChangesKeepEditing => 'Շարունակել խմբագրումը';

  @override
  String get wishlistSettingsMembersOnly =>
      'Այս ցուցակի կարգավորումները կարող են փոխել միայն նրա անդամները';

  @override
  String get homeMyWishlists => 'Իմ ցուցակները';

  @override
  String get homeNoWishlist => 'Դեռ ցուցակ չկա';

  @override
  String homeReceivedWishes(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ստացված ցանկություն',
    );
    return '$_temp0';
  }

  @override
  String get homeCardHide => 'Թաքցնել';

  @override
  String get homeCardLater => 'Ավելի ուշ';

  @override
  String get homeCardHidden => 'Քարտը թաքցված է';

  @override
  String homeCardPostponed(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Հետաձգվեց $days օրով',
      one: 'Հետաձգվեց մինչև վաղը',
    );
    return '$_temp0';
  }

  @override
  String get homeCardFriendBirthdayTodayOverline => 'Այսօ՜ր է';

  @override
  String homeCardFriendBirthdayTodayTitle(String pseudo) {
    return 'Շնորհավոր $pseudo-ի ծնունդը';
  }

  @override
  String get homeCardSeeTheirList => 'Դիտել ցուցակը';

  @override
  String homeCardFriendBirthdaySoonTitle(String pseudo) {
    return '$pseudo-ի ծննդյան օրը';
  }

  @override
  String get homeCardSeeTheirWishlists => 'Դիտել ցուցակները';

  @override
  String homeCardAfterPartyBirthdayOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Քո ծննդյան օրը $days օր առաջ էր',
      one: 'Քո ծննդյան օրը երեկ էր',
    );
    return '$_temp0';
  }

  @override
  String homeCardAfterPartyChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Սուրբ Ծնունդը $days օր առաջ էր',
      one: 'Սուրբ Ծնունդը երեկ էր',
    );
    return '$_temp0';
  }

  @override
  String get homeCardAfterPartyChristmasTitle => 'Ձմեռ պապը եկա՞վ';

  @override
  String get homeCardAfterPartyBirthdayTitle => 'Նվերներով ողողեցի՞ն';

  @override
  String get homeCardAfterPartyAction => 'Նշել ստացածս';

  @override
  String get homeCardAfterPartyNoList =>
      'Բացիր ներքևի համապատասխան ցուցակը և նշիր ստացածդ։';

  @override
  String homeCardBookedReminderBirthdayOverline(String pseudo, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օրից է',
      one: 'վաղն է',
      zero: 'այսօր է',
    );
    return 'Հիշեցում · $pseudo-ի ծննդյան օրը $_temp0';
  }

  @override
  String homeCardBookedReminderChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Սուրբ Ծնունդը $days օրից է',
      one: 'Սուրբ Ծնունդը վաղն է',
      zero: 'այսօր Սուրբ Ծնունդ է',
    );
    return 'Հիշեցում · $_temp0';
  }

  @override
  String homeCardBookedReminderTitle(String wish) {
    return 'Ամրագրել ես «$wish» ցանկությունը';
  }

  @override
  String get homeCardSeeTheWish => 'Դիտել ցանկությունը';

  @override
  String homeCardRemovedOverline(String pseudo) {
    return 'Փոփոխություն $pseudo-ի մոտ';
  }

  @override
  String get homeCardRemovedOverlineNoPseudo => 'Փոփոխություն ցուցակում';

  @override
  String homeCardRemovedTitle(String pseudo, String wish) {
    return '$pseudo հեռացրել է «$wish» ցանկությունը, որը դու ամրագրել էիր';
  }

  @override
  String get homeCardRemovedTitleNoPseudo =>
      'Քո ամրագրած ցանկություններից մեկը հեռացվել է';

  @override
  String get homeCardRemovedBody =>
      'Եթե արդեն գնել ես, միևնույն է, կարող ես նվիրել։ Իսկ եթե ոչ, ցուցակում ուրիշ գաղափարներ էլ կան։';

  @override
  String get homeCardRemovedBodyNoList =>
      'Եթե արդեն գնել ես, միևնույն է, կարող ես նվիրել։';

  @override
  String homeCardAcceptedTitle(String pseudo) {
    return '$pseudo ընդունեց ընկերության հայտդ';
  }

  @override
  String homeCardChristmasOverline(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Սուրբ Ծնունդը $days օրից է',
      one: 'Սուրբ Ծնունդը վաղն է',
      zero: 'Մեծ օրն է',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '«$name» ցուցակումդ $count ցանկություն կա',
      one: '«$name» ցուցակումդ 1 ցանկություն կա',
      zero: '«$name» ցուցակդ դատարկ է',
    );
    return '$_temp0';
  }

  @override
  String homeCardChristmasListTitleNoCount(String name) {
    return 'Քո «$name» ցուցակը';
  }

  @override
  String get homeCardChristmasListAction => 'Լրացնել';

  @override
  String get homeCardChristmasNoListTitle => 'Սուրբ Ծնունդը մոտենում է';

  @override
  String get homeCardChristmasNoListAction => 'Ստեղծել Սուրբ Ծննդյան ցուցակս';

  @override
  String get homeCardChristmasDayTitle => 'Ձմեռ պապը կարդացե՞լ է ցուցակդ';

  @override
  String get homeCardChristmasDayAction => 'Դիտել ցուցակս';

  @override
  String homeCardOnboardingStep(int step, int total) {
    return 'Քայլ $step/$total';
  }

  @override
  String get homeCardOnboardingWishlistTitle => 'Ստեղծիր առաջին ցուցակդ';

  @override
  String get homeCardOnboardingWishlistAction => 'Ստեղծել ցուցակ';

  @override
  String get homeCardOnboardingFriendTitle => 'Ավելացրու ընկեր';

  @override
  String get homeCardOnboardingFriendAction => 'Ավելացնել ընկեր';

  @override
  String get homeCardOnboardingBirthdayTitle => 'Ավելացրու ծննդյան օրդ';

  @override
  String get homeCardOnboardingBirthdayAction => 'Ավելացնել';

  @override
  String get homeCardOnboardingPhotoTitle => 'Ավելացրու լուսանկար';

  @override
  String get homeCardOnboardingPhotoAction => 'Ընտրել լուսանկար';

  @override
  String homeCardStaleOverline(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months ամիս առանց փոփոխության',
    );
    return '$_temp0';
  }

  @override
  String homeCardStaleTitle(String name) {
    return '«$name» ցուցակը դեռ արդիակա՞ն է';
  }

  @override
  String get homeCardStaleConfirm => 'Այո, ամեն ինչ լավ է';

  @override
  String get homeCardStaleReview => 'Վերանայել';

  @override
  String homeCardYearRecapOverline(String year) {
    return 'Քո $year Wishy տարին';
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
      other: '$count նվիրված',
    );
    return '$_temp0';
  }

  @override
  String homeCardYearRecapAwaited(String wish, String year) {
    return 'Եվ «$wish», որը քեզ սպասում էր $year թվականից';
  }

  @override
  String get homeCardYearRecapAction => 'Բացահայտել';

  @override
  String yearRecapScreenTitle(String year) {
    return 'Քո $year Wishy տարին';
  }

  @override
  String yearRecapReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ստացված ցանկություն',
    );
    return '$_temp0';
  }

  @override
  String yearRecapOffered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նվիրված ցանկություն',
    );
    return '$_temp0';
  }

  @override
  String yearRecapLongestAwaited(String wish, String date) {
    return 'Ամենասպասվածը՝ «$wish», ավելացված $date';
  }

  @override
  String yearRecapMostGifted(String pseudo) {
    return 'Ամենաշատ նվեր ստացած ընկերդ՝ $pseudo';
  }

  @override
  String get yearRecapBack => 'Հետ';

  @override
  String yearRecapProfileIntro(String year) {
    return '$year թվականին ես էի';
  }

  @override
  String get yearRecapShareButton => 'Կիսվել իմ տարով';

  @override
  String yearRecapShareImageHeader(String year) {
    return 'Իմ $year թվականը';
  }

  @override
  String get yearRecapShareFooter => 'Իսկ դու ո՞վ ես';

  @override
  String yearRecapShareText(String year) {
    return 'Իմ $year Wishy տարին · wishy-app.fr';
  }

  @override
  String get yearRecapProfilePatientTitle => 'Համբերատարը';

  @override
  String get yearRecapProfilePatientTagline => 'Ուզեցի։ Սպասեցի։ Ստացա։';

  @override
  String get yearRecapProfilePereNoelDiscretTitle => 'Գաղտնի Ձմեռ պապը';

  @override
  String get yearRecapProfilePereNoelDiscretTagline => 'Ոչ ոք չգիտի, որ ես էի։';

  @override
  String get yearRecapProfileGateTitle => 'Երես առածը';

  @override
  String get yearRecapProfileGateTagline => 'Շատ խելոք էի։ Կարծեմ։';

  @override
  String get yearRecapProfileEquilibristeTitle => 'Լարախաղացը';

  @override
  String get yearRecapProfileEquilibristeTagline => 'Դու՝ ինձ, ես՝ քեզ։';

  @override
  String get yearRecapProfileReveurTitle => 'Երազողը';

  @override
  String get yearRecapProfileReveurTagline => 'Երազելն անվճար է։';

  @override
  String get yearRecapProfileRassembleurTitle => 'Համախմբողը';

  @override
  String get yearRecapProfileRassembleurTagline => 'Շատ ընկեր, շատ նվեր։';

  @override
  String get yearRecapProfileAmiFideleTitle => 'Հավատարիմ ընկերը';

  @override
  String get yearRecapProfileAmiFideleTagline => 'Ում պետք է, կհասկանա։';

  @override
  String get yearRecapProfileDernierMomentTitle => 'Վերջին րոպեի վարպետը';

  @override
  String get yearRecapProfileDernierMomentTagline =>
      'Ճնշման տակ ավելի լավ եմ աշխատում։';

  @override
  String get yearRecapProfileOrganiseTitle => 'Կազմակերպվածը';

  @override
  String get yearRecapProfileOrganiseTagline =>
      'Փաթեթը դեռ նոր է բացված, ցուցակն արդեն թարմացված է։';

  @override
  String get yearRecapProfileMinimalisteTitle => 'Մինիմալիստը';

  @override
  String get yearRecapProfileMinimalisteTagline => 'Քիչ, բայց լավ։';

  @override
  String yearRecapReceivedShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ստացված',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatPatient(int days, String wish) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օր',
    );
    return '$_temp0 «$wish» ցանկության համար';
  }

  @override
  String yearRecapStatPatientShare(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days օր սպասում',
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
      other: '$count ավելացված ցանկություն',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatRassembleur(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նոր ընկեր',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatAmiFidele(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նվեր նույն մարդուն',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatDernierMoment(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count նվեր՝ ամրագրված վերջին րոպեին',
    );
    return '$_temp0';
  }

  @override
  String yearRecapStatOrganise(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ցանկություն՝ նշված հենց մեծ օրը',
    );
    return '$_temp0';
  }

  @override
  String priceConvertedApprox(String amount) {
    return 'մոտ $amount';
  }

  @override
  String homeCardReceiptRequestOverline(String pseudo) {
    return '$pseudo-ի հարցումը';
  }

  @override
  String get homeCardReceiptRequestOverlineNoPseudo => 'Հարց նվերի մասին';

  @override
  String homeCardReceiptRequestTitle(String pseudo, String wish) {
    return '$pseudo-ն կարծում է, որ քեզ նվիրել է $wish։ Ստացե՞լ ես այն։';
  }

  @override
  String homeCardReceiptRequestTitleNoPseudo(String wish) {
    return 'Ինչ-որ մեկը կարծում է, որ քեզ նվիրել է $wish։ Ստացե՞լ ես այն։';
  }

  @override
  String homeCardReceiptConfirmedTitle(String pseudo, String wish) {
    return '$pseudo-ն ստացել է $wish';
  }

  @override
  String homeCardReceiptConfirmedTitleNoPseudo(String wish) {
    return 'Նվերը ստացվել է՝ $wish';
  }

  @override
  String get homeCardReceiptConfirmedBody => 'Նվերդ տեղ է հասել։';

  @override
  String get receiptRequestAnswerReceived => 'Այո, ստացել եմ';

  @override
  String get receiptRequestAnswerNotYet => 'Դեռ ոչ';

  @override
  String receiptRequestOwnerQuestion(String pseudo) {
    return '$pseudo-ն կարծում է, որ քեզ նվիրել է այս ցանկությունը։ Ստացե՞լ ես այն։';
  }

  @override
  String get receiptRequestOwnerQuestionNoPseudo =>
      'Ինչ-որ մեկը կարծում է, որ քեզ նվիրել է այս ցանկությունը։ Ստացե՞լ ես այն։';

  @override
  String receiptRequestAnswered(String pseudo) {
    return 'Նշված է, կտեղեկացնենք $pseudo-ին';
  }

  @override
  String get receiptRequestAnsweredNoPseudo => 'Նշված է';

  @override
  String get receiptRequestNoLongerWaiting =>
      'Այս հարցումն այլևս պատասխանի չի սպասում';

  @override
  String get receiptRequestSendButton => 'Հարցնել՝ արդյոք ստացվել է';

  @override
  String receiptSheetAskExplanation(String pseudo) {
    return '$pseudo-ն կկարողանա հաստատել, որ ստացել է այս նվերը։ Հարցումից նա կիմանա, որ նվերը քեզնից է․ եթե դեռ անակնկալ է, սպասիր, մինչև նվիրես։';
  }

  @override
  String get receiptSheetAskExplanationNoPseudo =>
      'Ցուցակի տերը կկարողանա հաստատել, որ ստացել է այս նվերը։ Հարցումից նա կիմանա, որ նվերը քեզնից է․ եթե դեռ անակնկալ է, սպասիր, մինչև նվիրես։';

  @override
  String get receiptRequestSent => 'Հարցումն ուղարկված է';

  @override
  String get receiptRequestCancelButton => 'Չեղարկել հարցումը';

  @override
  String receiptRequestNotYetStatus(String pseudo) {
    return '$pseudo-ն դեռ չի ստացել այն';
  }

  @override
  String get receiptRequestNotYetStatusNoPseudo => 'Դեռ չի ստացվել';

  @override
  String receiptRequestAskAgainOn(String date) {
    return 'Նորից հարցնել կկարողանաս՝ սկսած $date';
  }

  @override
  String get receiptRequestAskAgainButton => 'Նորից հարցնել';

  @override
  String receiptRequestReceivedStatus(String pseudo) {
    return '$pseudo-ն հաստատեց, որ ստացել է այն';
  }

  @override
  String get receiptRequestReceivedStatusNoPseudo => 'Ստացումը հաստատված է';

  @override
  String get receiptRequestAlreadyGiven =>
      'Այս նվերն արդեն նշված է որպես ստացված';

  @override
  String get receiptRequestTooSoon => 'Նորից հարցնել կկարողանաս մի քանի օրից';

  @override
  String get bookingAlreadyReceived =>
      'Նվերդ ստացվել է, ամրագրումդ այլևս չի կարող փոխվել';

  @override
  String receiptPillOwner(String pseudo) {
    return '$pseudo՝ ստացե՞լ ես';
  }

  @override
  String get receiptPillOwnerGeneric => 'Ստացե՞լ ես';

  @override
  String get receiptPillPending => 'Հարցումն ուղարկված է';

  @override
  String get receiptPillNotYet => 'Դեռ չի ստացվել';

  @override
  String receiptPillReceived(String pseudo) {
    return '$pseudo-ն ստացել է';
  }

  @override
  String get receiptPillReceivedNoPseudo => 'Ստացված է';

  @override
  String get receiptSheetTitle => 'Ստացման հաստատում';

  @override
  String get receiptSheetAskTitle => 'Նվերդ տեղ հասե՞լ է';

  @override
  String get receiptSheetAskButton => 'Խնդրել հաստատում';

  @override
  String receiptSheetOwnerBody(String pseudo) {
    return 'Պատասխանիդ մասին կտեղեկացնենք $pseudo-ին։';
  }

  @override
  String get receiptSheetOwnerBodyNoPseudo =>
      'Պատասխանիդ մասին կտեղեկացնենք նվիրողին։';

  @override
  String receiptSheetRequestedOn(String date) {
    return 'Հարցված է՝ $date';
  }

  @override
  String receiptSheetOnDate(String date) {
    return '$date';
  }

  @override
  String receiptSheetWaiting(String pseudo) {
    return '$pseudo-ն դեռ չի պատասխանել';
  }

  @override
  String get receiptSheetWaitingNoPseudo => 'Սպասում ենք պատասխանի';

  @override
  String get bookedWishReceiptPending => 'Հարցումն ուղարկված է';

  @override
  String get bookedWishReceiptNotYet => 'Դեռ չի ստացվել';

  @override
  String get wishReceiptRequestBadge => 'Խնդրվել է ստացման հաստատում';

  @override
  String get pushChannelFriendsName => 'Ընկերներ';

  @override
  String get pushChannelFriendsDescription =>
      'Ընկերության հարցումներ և նոր ընկերներ';

  @override
  String get pushChannelFriendBirthdaysName => 'Ծննդյան օրեր';

  @override
  String get pushChannelFriendBirthdaysDescription =>
      'Ընկերներիդ ծննդյան օրերը';

  @override
  String get pushChannelBookingsName => 'Ամրագրումներ';

  @override
  String get pushChannelBookingsDescription =>
      'Քո ցանկություններին վերաբերող ամրագրումներ';

  @override
  String get pushChannelSharedListsName => 'Համատեղ ցուցակներ';

  @override
  String get pushChannelSharedListsDescription =>
      'Հրավերներ և ավելացումներ համատեղ ցուցակներում';

  @override
  String get pushChannelReceiptRequestsName => 'Ստացման հաստատումներ';

  @override
  String get pushChannelReceiptRequestsDescription =>
      'Նվերի ստացումը հաստատելու հարցումներ';

  @override
  String get pushChannelRemindersName => 'Հիշեցումներ';

  @override
  String get pushChannelRemindersDescription =>
      'Հիշեցումներ, որ նվերը չմոռանաս';

  @override
  String get pushAskTitle => 'Ուզո՞ւմ ես իմանալ';

  @override
  String pushAskFriendRequestSent(String pseudo) {
    return 'Wishy-ն կզգուշացնի քեզ, երբ $pseudo-ը ընդունի քո հարցումը։';
  }

  @override
  String get pushAskFriendRequestSentNoPseudo =>
      'Wishy-ն կզգուշացնի քեզ, երբ քո հարցումը ընդունվի։';

  @override
  String get pushAskFriendRequestAccepted =>
      'Wishy-ն կզգուշացնի քեզ, երբ ընկերներից մեկի ծննդյան օրը մոտենա։';

  @override
  String get pushAskWishBooked =>
      'Wishy-ն կզգուշացնի քեզ, երբ քո նվերների հետ կապված ինչ-որ բան քո ուշադրությանը կարիք ունենա, օրինակ՝ հաստատում, որ քո նվերը ստացվել է։';

  @override
  String pushAskCollaboratorInvited(String pseudo) {
    return 'Wishy-ն կզգուշացնի քեզ, երբ $pseudo-ը ընդունի քո հրավերը։';
  }

  @override
  String get pushAskCollaboratorInvitedNoPseudo =>
      'Wishy-ն կզգուշացնի քեզ, երբ ընկերներդ ընդունեն քո հրավերը։';

  @override
  String get pushAskInvitationAccepted =>
      'Wishy-ն կզգուշացնի քեզ, երբ որևէ մեկը ցանկություն ավելացնի այս ցանկում։';

  @override
  String pushAskReceiptRequested(String pseudo) {
    return 'Wishy-ն կզգուշացնի քեզ, երբ $pseudo-ը հաստատի ստացումը։';
  }

  @override
  String get pushAskReceiptRequestedNoPseudo =>
      'Wishy-ն կզգուշացնի քեզ, երբ ցանկի տերը հաստատի ստացումը։';

  @override
  String get pushAskActivate => 'Միացնել';

  @override
  String get pushAskLater => 'Ավելի ուշ';

  @override
  String get groupGiftOverTarget =>
      'Այս գումարը գերազանցում է հավաքելու համար մնացածը։';

  @override
  String get groupGiftReceived => 'Այս նվերն արդեն ստացվել է։';

  @override
  String get groupGiftDisabled => 'Այս ցանկությունն այլևս ընդհանուր նվեր չէ։';

  @override
  String get wishIsGroupGift => 'Այս ցանկությունը դարձել է ընդհանուր նվեր։';

  @override
  String get wishHasBookings =>
      'Այս ցանկությունն արդեն ամրագրված է, այն չի կարող դառնալ ընդհանուր նվեր։';

  @override
  String get groupGiftHasContributions =>
      'Ընկերներն արդեն մասնակցում են, այս ցանկությունը մնում է ընդհանուր նվեր։';

  @override
  String get groupGiftCurrencyLocked =>
      'Ընկերներն արդեն մասնակցում են, արժույթն այլևս չի կարող փոխվել։';

  @override
  String get groupGiftLabel => 'Ընդհանուր նվեր';

  @override
  String get groupGiftSwitchDescription =>
      'Ընկերներդ մասնակցում են գումարով՝ ամրագրելու փոխարեն։';

  @override
  String get groupGiftSwitchNeedsPrice =>
      'Ավելացրու գին․ դա այն նպատակն է, որը ընկերներդ կհավաքեն։';

  @override
  String get groupGiftFormHelp =>
      'Գինը դառնում է նպատակ։ Wishy-ն գումար չի հավաքում․ ավելացրու քո դրամահավաքի հղումը, եթե ունես։';

  @override
  String get groupGiftPotUrlLabel => 'Դրամահավաքի հղում (ըստ ցանկության)';

  @override
  String get groupGiftLockedByContributions =>
      'Ընկերներն արդեն մասնակցում են․ այս ցանկությունը մնում է ընդհանուր նվեր՝ այս արժույթով։';

  @override
  String get groupGiftNeedsPrice =>
      'Ընդհանուր նվերին գին է պետք․ դա հասնելու նպատակն է։';

  @override
  String groupGiftCardProgress(String percent, String target) {
    return '$target-ից $percent';
  }

  @override
  String get unknownUser => 'Անհայտ օգտատեր';

  @override
  String get groupGiftContribute => 'Մասնակցել';

  @override
  String get groupGiftModify => 'Փոխել մասնակցությունս';

  @override
  String get groupGiftWithdraw => 'Հետ վերցնել մասնակցությունս';

  @override
  String get groupGiftWithdrawDialogTitle => 'Հետ վերցնել մասնակցությունը';

  @override
  String get groupGiftWithdrawDialogExplanation =>
      'Համոզվա՞ծ ես, որ ուզում ես հետ վերցնել քո մասնակցությունն այս ընդհանուր նվերին։';

  @override
  String get groupGiftContributionSaved => 'Մասնակցությունդ պահպանվեց։';

  @override
  String get groupGiftContributionWithdrawn => 'Մասնակցությունդ հետ վերցվեց։';

  @override
  String get groupGiftOpenPot => 'Բացել դրամահավաքը';

  @override
  String get groupGiftProgressHidden =>
      'Ընկերներդ կարող են մասնակցել գումարով։ Առաջընթացը մնում է անակնկալ։';

  @override
  String groupGiftRaised(String raised, String target) {
    return '$target-ից հավաքվել է $raised';
  }

  @override
  String groupGiftRemaining(String amount) {
    return 'Մնում է $amount';
  }

  @override
  String get groupGiftComplete => 'Նպատակը հասված է';

  @override
  String groupGiftMyContribution(String amount) {
    return 'Քո մասնակցությունը՝ $amount';
  }

  @override
  String groupGiftNamesAnd(String names, String last) {
    return '$names և $last';
  }

  @override
  String groupGiftNamesAndOthers(String names, int count) {
    return '$names և ևս $count հոգի';
  }

  @override
  String groupGiftAmountOverRemaining(String amount) {
    return 'Հավաքելու համար մնացել է $amount։';
  }

  @override
  String groupGiftTheRest(String amount) {
    return 'Մնացածը · $amount';
  }

  @override
  String get groupGiftNoMoneyReminder =>
      'Wishy-ն գումար չի հավաքում․ դու ինքդ ես վճարում կազմակերպչին կամ դրամահավաքին։';

  @override
  String homeCardContributionReminderTitle(String wish) {
    return 'Մասնակցում ես «$wish» ցանկությանը';
  }

  @override
  String homeCardRemovedContributionTitle(String pseudo, String wish) {
    return '$pseudo հեռացրել է «$wish» ցանկությունը, որին դու մասնակցում էիր';
  }

  @override
  String get homeCardRemovedContributionTitleNoPseudo =>
      'Ընդհանուր նվերներից մեկը, որին մասնակցում էիր, հեռացվել է';

  @override
  String get homeCardRemovedContributionBody =>
      'Եթե արդեն վճարել ես քո մասը, խոսիր կազմակերպչի հետ։ Իսկ եթե ոչ, ցուցակում ուրիշ գաղափարներ էլ կան։';

  @override
  String get homeCardRemovedContributionBodyNoList =>
      'Եթե արդեն վճարել ես քո մասը, խոսիր կազմակերպչի հետ։';

  @override
  String get groupGiftCurrencyChanged =>
      'Այս ցանկության արժույթը հենց նոր փոխվեց։ Ստուգիր գումարը և նորից փորձիր։';
}
