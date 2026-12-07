import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../domain/catalog/ingredient_vocabulary.dart';
import '../../../domain/models/allergy_models.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('pl'), Locale('en')];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String text(String key) =>
      (_values[locale.languageCode] ?? _values['en']!)[key] ?? key;

  String restrictionName(Restriction restriction) =>
      IngredientVocabulary.forRestriction(
        restriction,
      )?.name(locale.languageCode) ??
      restriction.displayName;

  String ingredientName(String id, String fallback) {
    final term = IngredientVocabulary.byId(id);
    if (term != null) return term.name(locale.languageCode);
    final key = 'ingredient:$id';
    final translated = text(key);
    return translated == key ? fallback : translated;
  }

  /// How a household member relates to the account owner.
  String relation(ProfileSubjectType type, {bool owner = false}) => owner
      ? text('relationSelf')
      : text(switch (type) {
          ProfileSubjectType.partner => 'relationPartner',
          ProfileSubjectType.child => 'relationChild',
          ProfileSubjectType.self ||
          ProfileSubjectType.other => 'relationOther',
        });

  /// Fills a `{name}`-style placeholder.
  String format(String key, Map<String, String> values) => values.entries.fold(
    text(key),
    (value, entry) => value.replaceAll('{${entry.key}}', entry.value),
  );

  String scanSource(ScanSource source) => text(switch (source) {
    ScanSource.barcode => 'barcodeSource',
    ScanSource.labelOcr => 'labelSource',
    ScanSource.manual => 'manualEntry',
  });

  static const _values = <String, Map<String, String>>{
    'en': {
      'matchedRestrictions': 'Matched ingredients',
      'deleteAccount': 'Delete account and data',
      'confirmLocalDelete':
          'Permanently delete this profile and its saved scans from this device?',
      'enterPassword': 'Enter your password.',
      'noIngredientFound': 'No matching ingredient. Try another name.',
      'scanProduct': 'Check a product',
      'barcodeActionHint': 'Look up a packaged food',
      'labelActionHint': 'Photograph or type the ingredients',
      'chooseAllergens': 'Select the allergens you want to check for.',
      'selectedCount': 'Selected',
      'chooseIngredients': 'Choose allergens',
      'optionalGuardian': 'For parents and guardians',
      'yourAccount': 'Your account',
      'showPassword': 'Show password',
      'hidePassword': 'Hide password',
      'filters': 'Filters',
      'clearFilters': 'Clear filters',
      'manualBarcode': 'Enter the number manually',
      'captureLabel': 'Photograph the ingredients',
      'historyDeviceDelete':
          'Permanently remove all scans saved on this device?',
      'feedbackFailed': 'Could not send the report. Please try again.',
      'noHistoryHint': 'Your results will appear here after your first scan.',
      'ingredients': 'Ingredients',
      'cropLabel': 'Crop label photo',
      'turnTorchOn': 'Turn flashlight on',
      'turnTorchOff': 'Turn flashlight off',
      'barcodeCameraPermission':
          'Allow camera access in Settings to scan a barcode.',
      'barcodeCameraUnavailable':
          'Camera unavailable. Enter the barcode number below.',
      'incompleteEvidence':
          'The available ingredient information is incomplete.',
      'productDataAttribution': 'Product data from Open Food Facts',
      'connectForSetup':
          'Connect to the internet once to set up label scanning.',
      'historyAllDelete':
          'Permanently remove all scans of this account, on all your devices?',
      'waitingToUpload':
          'Saved on this phone. It will sync when you are online.',
      'signOut': 'Sign out',
      'signOutFailed': 'Could not sign out. Try again.',
      'signIn': 'Sign in',
      'signInFailed': 'Could not sign in. Check your details and try again.',
      'continueGuest': 'Continue as a guest',
      'exportSaved': 'Export saved.',
      'exportSavedIos':
          'Export saved in Files under On My iPhone or iPad, in the Allergy Scanner folder.',
      'exportFailed': 'Could not export the data. Try again.',
      'deviceHistoryError': 'Could not open the scans saved on this phone.',
      'onlineChangeFailed':
          'Could not save the change. Check your connection and try again.',
      'deleteFailed': 'Could not delete the data. Try again.',
      'barcodeNeedsInternet':
          'Barcode lookup needs internet. Retry or scan the label.',
      'checkWithAi': 'Check with AI',
      'checkWithAiDisclosure':
          'Send the reviewed label text to the server to check for spelling errors?',
      'aiCheckFailed':
          'AI check unavailable. Your device result is still saved.',
      'aiCheckNoMatch': 'The AI check found no additional possible matches.',
      'aiCheckAddedMatch': 'Possible matches were added. Check the label.',
      'possibleIngredient': 'Possible ingredient match',
      'possibleTrace': 'Possible match in trace warning',
      'ingredient:en:added-sugar': 'Added sugar',
      'ingredient:en:disaccharide': 'Disaccharide',
      "ingredient:en:wheat": "Wheat",
      "ingredient:en:wheat-flour": "Wheat flour",
      "ingredient:en:wheat-starch": "Wheat starch",
      "ingredient:en:rye": "Rye",
      "ingredient:en:barley": "Barley",
      "ingredient:en:oats": "Oats",
      "ingredient:en:oat": "Oat",
      "ingredient:en:spelt": "Spelt",
      "ingredient:en:almond": "Almond",
      "ingredient:en:almonds": "Almonds",
      "ingredient:en:hazelnut": "Hazelnut",
      "ingredient:en:hazelnuts": "Hazelnuts",
      "ingredient:en:walnut": "Walnut",
      "ingredient:en:walnuts": "Walnuts",
      "ingredient:en:cashew-nuts": "Cashews",
      "ingredient:en:pistachio": "Pistachio",
      "ingredient:en:soy-lecithin": "Soy lecithin",
      "ingredient:en:soya-lecithin": "Soy lecithin",
      "ingredient:en:soybean": "Soybean",
      "ingredient:en:whey": "Whey",
      "ingredient:en:whey-powder": "Whey powder",
      "ingredient:en:casein": "Casein",
      "ingredient:en:milk-powder": "Milk powder",
      "ingredient:en:skimmed-milk-powder": "Skimmed milk powder",
      "ingredient:en:skimmed-milk": "Skimmed milk",
      "ingredient:en:whole-milk-powder": "Whole milk powder",
      "ingredient:en:lactose": "Lactose",
      "ingredient:en:butter": "Butter",
      "ingredient:en:cream": "Cream",
      "ingredient:en:cheese": "Cheese",
      "ingredient:en:egg": "Egg",
      "ingredient:en:egg-white": "Egg white",
      "ingredient:en:egg-yolk": "Egg yolk",
      "ingredient:en:egg-powder": "Egg powder",

      "cancel": "Cancel",
      "didYouMean": "Did you mean…",
      "unknownIngredient": "Ingredient not recognized",
      "exactPhraseOnly":
          "“{name}” is not in our ingredient list. Labels will be checked for this exact phrase only, without other word forms, synonyms or typos.",
      "addAnyway": "Add anyway",
      "exactPhraseLegend":
          "Not recognized: labels are checked for the exact phrase only.",
      "keepProfile": "Keep this profile across devices",
      "continueGoogle": "Continue with Google",
      "continueApple": "Continue with Apple",
      "signInWithEmail": "Sign in with email",
      "createWithEmail": "Create an account with email",
      "createAccount": "Create account",
      "createAccountFailed": "Could not create your account. Please try again.",
      "emailAlreadyUsed": "This email is already in use.",
      "emailAlreadyUsedGuest":
          "This email already has an account. Use “I already have an account” to sign in.",
      "signInExisting": "I already have an account",
      "switchAccountTitle": "Sign in to an existing account?",
      "switchAccountBody":
          "You will switch to that account's profile and history. The guest profile and scans on this phone are not moved to it and will be removed from this phone. To keep them, create a new account instead.",
      "switchAccountConfirm": "Sign in",
      "googleAccountExists":
          "This Google account already has a profile. Sign in to it instead?",
      "accountLinked": "Account linked.",
      "linkEmailAccount": "Link email account",
      "email": "Email",
      "password": "Password",
      "link": "Link account",
      "accountLinkFailed": "Could not link your account. Please try again.",
      "authInvalidEmail": "Enter a valid email address.",
      "authWeakPassword": "Choose a stronger password (at least 6 characters).",
      "authAlreadyUsed": "This account is already linked to another profile.",
      "authCancelled": "Sign-in was cancelled.",
      "authUnavailable": "This sign-in method is unavailable.",
      "authRecentLogin": "Please sign in again before continuing.",
      "authTooManyRequests": "Too many attempts. Please try again later.",
      "restrictionResolveFailed":
          "Could not check this ingredient. Please try again.",
      "barcodeSource": "Barcode",
      "labelSource": "Label photo",
      "done": "Done",

      'startupFailed': 'Could not load your profile',
      'startupTimeout':
          'The server is taking too long to respond. Please try again.',
      'startupAuthenticationFailed':
          'Your session could not be verified. Try again.',
      'networkUnavailable':
          'Cannot reach the server. Check your connection and try again.',
      'scanTimeout':
          'This is taking too long. Try again or enter the ingredients manually.',
      'permissionDenied':
          'Camera or photo access was denied. Enable access in Settings.',
      'unreadableImage':
          'No readable text was found. Try a clearer photo or enter ingredients manually.',
      'authenticationFailed':
          'Your session could not be verified. Restart the app and try again.',
      'unexpectedFailure': 'Something went wrong. Please try again.',
      'selectingImage': 'Selecting photo…',
      'croppingImage': 'Cropping photo…',
      'readingImage': 'Reading ingredients…',
      'analyzingLabel': 'Analyzing ingredients…',
      'cancelReading': 'Cancel reading',
      'retry': 'Try again',
      'historyWarning': 'Could not sync scan history.',
      'ocrTimeout':
          'Reading the photo took too long. Try another photo or enter ingredients manually.',
      'appName': 'Allergy Scanner',
      'continue': 'Continue',
      'onboardingTitle': 'Set up your safety profile',
      'adultConsent': 'I confirm that I am at least 18 years old.',
      'healthConsent':
          'I explicitly consent to processing allergy and intolerance data for product checks.',
      'guardianConsent':
          'I am the parent or legal guardian if this profile represents a child.',
      'household': 'Household',
      'householdHint':
          'Add the people you shop or cook for. Each person keeps their own allergens.',
      'addPerson': 'Add person',
      'householdFull': 'A household can have up to 8 people.',
      'relationSelf': 'You',
      'relationPartner': 'Partner',
      'relationChild': 'Child',
      'relationOther': 'Other person',
      'ownProfileFor': 'Your profile is for',
      'partner': 'Partner',
      'otherPerson': 'Someone else',
      'whoIsThis': 'Who is this?',
      'personName': 'Name',
      'yourName': 'Your name',
      'nameRequired': 'Required',
      'newPerson': 'New person',
      'editPerson': 'Edit person',
      'savePerson': 'Save person',
      'removePerson': 'Remove person',
      'confirmRemovePerson':
          'Remove {name} from your household? Products will no longer be checked for their allergens.',
      'noAllergensSelected': 'No allergens selected yet',
      'checkingFor': 'Checking for',
      'everyone': 'Everyone',
      'change': 'Change',
      'whoWillEat': 'Who will eat it?',
      'whoWillEatHint':
          'Products are checked against the allergens of everyone you select.',
      'addFamilyMember': 'Add a family member',
      'checkedFor': 'Checked for',
      'notSafeFor': 'Conflict for {names}',
      'checkFor': 'Check carefully for {names}',
      'safeForAll': 'No conflicts found for anyone selected',
      'affects': 'Affects',
      'checkingForScan': 'Checking for: {names}',
      'profileTitle': 'Safety profile',
      'self': 'Myself',
      'child': 'A child',
      'alias': 'Profile name',
      'euAllergens': 'EU regulated allergens',
      'customAvoids': 'Other ingredients to avoid',
      'customHint': 'Add one ingredient',
      'add': 'Add',
      'saveProfile': 'Save profile',
      'home': 'Home',
      'backToHome': 'Back to home',
      'history': 'History',
      'profile': 'Profile',
      'scanBarcode': 'Scan barcode',
      'scanLabel': 'Scan ingredient label',
      'recentScans': 'Recent scans',
      'viewAllScans': 'View all',
      'noScans': 'No scans yet.',
      'searchHistory': 'Search history',
      'lastThirtyDays': 'Last 30 days',
      'noMatchingScans': 'No scans match these filters.',
      'barcodeTitle': 'Barcode scanner',
      'barcodeNumber': 'Barcode number',
      'useCode': 'Check barcode',
      'invalidBarcode': 'Enter the full number printed below the barcode.',
      'scanAgain': 'Scan again',
      'ingredientsInstead': 'Scan ingredients instead',
      'labelTitle': 'Ingredient scanner',
      'takePhoto': 'Take photo',
      'addPhoto': 'Add photo',
      'unjoinedPhotoGuidance':
          'Check the order of the label sections before confirming.',
      'gallery': 'Choose photo',
      'imageRequestInProgress': 'The camera is already opening. Please wait.',
      'imagePermissionDenied':
          'Camera or photo access was denied. Enable it in Settings.',
      'imageCaptureFailed': 'The image could not be opened. Please try again.',
      'ocrReview': 'Review text for analysis',
      'analyzedText': 'Label text used in analysis',
      'possibleReading': 'Possible reading',
      'completeConfirm':
          'I checked this text against the package. It includes the full ingredients list and every “may contain” statement.',
      'analyze': 'Analyze ingredients',
      'manualEntry': 'Manual entry',
      'processing': 'Processing…',
      'resultTitle': 'Scan result',
      'danger': 'Conflict detected',
      'caution': 'Review required',
      'noConflict': 'No profile conflicts detected',
      'inconclusive': 'Unable to determine',
      'mainIngredient': 'Main ingredient',
      'traceStatement': 'Trace warning',
      'disclaimer':
          'Always check the package label before consuming the product.',
      'repeatScan': 'Repeat scan',
      'reportResult': 'Report an incorrect result',
      'feedbackHint': 'What appears incorrect?',
      'feedbackSent': 'Thank you. The report was sent.',
      'send': 'Send',
      'delete': 'Delete',
      'deleteAll': 'Delete all history',
      'privacy': 'Privacy and data',
      'account': 'Account',
      'guestAccount': 'Guest',
      'guestAccountHint':
          'Your profile is kept only for this installation. Create an account to keep it after reinstalling the app or on a new phone.',
      'localGuestHint': 'Your profile is stored only on this device.',
      'signInMethod': 'Sign-in method',
      'methodEmail': 'Email and password',
      'methodGoogle': 'Google',
      'methodApple': 'Apple',
      'memberSince': 'Account created',
      'changePassword': 'Change password',
      'passwordResetConfirm':
          'We will email a link to set a new password to {email}.',
      'passwordResetSent': 'Check {email} for a link to set a new password.',
      'passwordResetFailed': 'Could not send the email. Try again.',
      'forgotPassword': 'Forgot password?',
      'signInHint': 'Enter the email and password of your account.',
      'createAccountHint':
          'Your profile and scan history will be saved to this account. The password needs at least 6 characters.',
      'passwordResetSentAny':
          'If {email} has an account, we sent it a link to set a new password. Check your inbox and spam folder.',
      'deleteData': 'Delete profile and local data',
      'exportData': 'Export my data',
      'copyExport': 'Copy export',
      'confirmDelete': 'Permanently delete the account and all data?',
      'language': 'Language',
      'editProfile': 'Edit profile',
    },
    'pl': {
      'matchedRestrictions': 'Pasujące składniki',
      'deleteAccount': 'Usuń konto i dane',
      'confirmLocalDelete':
          'Trwale usunąć ten profil i zapisane skany z tego urządzenia?',
      'enterPassword': 'Wpisz hasło.',
      'noIngredientFound': 'Nie znaleziono składnika. Spróbuj innej nazwy.',
      'scanProduct': 'Sprawdź produkt',
      'barcodeActionHint': 'Wyszukaj produkt po kodzie',
      'labelActionHint': 'Zrób zdjęcie składu lub wpisz go ręcznie',
      'chooseAllergens': 'Wybierz alergeny, które chcesz wykrywać.',
      'selectedCount': 'Wybrano',
      'chooseIngredients': 'Wybierz alergeny',
      'optionalGuardian': 'Dla rodziców i opiekunów',
      'yourAccount': 'Twoje konto',
      'showPassword': 'Pokaż hasło',
      'hidePassword': 'Ukryj hasło',
      'filters': 'Filtry',
      'clearFilters': 'Wyczyść filtry',
      'manualBarcode': 'Wpisz numer ręcznie',
      'captureLabel': 'Zrób zdjęcie składu',
      'historyDeviceDelete':
          'Trwale usunąć wszystkie skany zapisane na tym urządzeniu?',
      'feedbackFailed': 'Nie udało się wysłać zgłoszenia. Spróbuj ponownie.',
      'noHistoryHint': 'Po pierwszym skanowaniu zobaczysz tutaj swoje wyniki.',
      'ingredients': 'Składniki',
      'cropLabel': 'Przytnij zdjęcie etykiety',
      'turnTorchOn': 'Włącz latarkę',
      'turnTorchOff': 'Wyłącz latarkę',
      'barcodeCameraPermission':
          'Włącz dostęp do aparatu w ustawieniach, aby zeskanować kod kreskowy.',
      'barcodeCameraUnavailable':
          'Aparat jest niedostępny. Wpisz numer kodu kreskowego poniżej.',
      'incompleteEvidence': 'Dostępne informacje o składnikach są niepełne.',
      'productDataAttribution': 'Dane produktu z Open Food Facts',
      'connectForSetup':
          'Połącz się raz z internetem, aby skonfigurować skanowanie etykiet.',
      'historyAllDelete':
          'Trwale usunąć wszystkie skany tego konta na wszystkich Twoich urządzeniach?',
      'waitingToUpload':
          'Zapisano na tym telefonie. Zsynchronizuje się po połączeniu z internetem.',
      'signOut': 'Wyloguj się',
      'signOutFailed': 'Nie udało się wylogować. Spróbuj ponownie.',
      'signIn': 'Zaloguj się',
      'signInFailed':
          'Nie udało się zalogować. Sprawdź dane i spróbuj ponownie.',
      'continueGuest': 'Kontynuuj jako gość',
      'exportSaved': 'Zapisano plik z danymi.',
      'exportSavedIos':
          'Plik zapisano w aplikacji Pliki, w folderze Allergy Scanner na tym urządzeniu.',
      'exportFailed': 'Nie udało się wyeksportować danych. Spróbuj ponownie.',
      'deviceHistoryError':
          'Nie udało się otworzyć skanów zapisanych na tym telefonie.',
      'onlineChangeFailed':
          'Nie udało się zapisać zmian. Sprawdź połączenie i spróbuj ponownie.',
      'deleteFailed': 'Nie udało się usunąć danych. Spróbuj ponownie.',
      'barcodeNeedsInternet':
          'Wyszukiwanie po kodzie wymaga internetu. Spróbuj ponownie lub zeskanuj etykietę.',
      'checkWithAi': 'Sprawdź z AI',
      'checkWithAiDisclosure':
          'Czy wysłać sprawdzony tekst etykiety do serwera, aby wykryć błędy w pisowni?',
      'aiCheckFailed':
          'Sprawdzanie z AI jest niedostępne. Wynik nadal jest zapisany na telefonie.',
      'aiCheckNoMatch': 'AI nie znalazła dodatkowych możliwych dopasowań.',
      'aiCheckAddedMatch': 'Dodano możliwe dopasowania. Sprawdź etykietę.',
      'possibleIngredient': 'Możliwe dopasowanie składnika',
      'possibleTrace': 'Możliwe dopasowanie w ostrzeżeniu o śladach',
      'ingredient:en:added-sugar': 'Dodany cukier',
      'ingredient:en:disaccharide': 'Dwucukier',
      "ingredient:en:wheat": "Pszenica",
      "ingredient:en:wheat-flour": "Mąka pszenna",
      "ingredient:en:wheat-starch": "Skrobia pszenna",
      "ingredient:en:rye": "Żyto",
      "ingredient:en:barley": "Jęczmień",
      "ingredient:en:oats": "Owies",
      "ingredient:en:oat": "Owies",
      "ingredient:en:spelt": "Orkisz",
      "ingredient:en:almond": "Migdał",
      "ingredient:en:almonds": "Migdały",
      "ingredient:en:hazelnut": "Orzech laskowy",
      "ingredient:en:hazelnuts": "Orzechy laskowe",
      "ingredient:en:walnut": "Orzech włoski",
      "ingredient:en:walnuts": "Orzechy włoskie",
      "ingredient:en:cashew-nuts": "Orzechy nerkowca",
      "ingredient:en:pistachio": "Pistacja",
      "ingredient:en:soy-lecithin": "Lecytyna sojowa",
      "ingredient:en:soya-lecithin": "Lecytyna sojowa",
      "ingredient:en:soybean": "Soja",
      "ingredient:en:whey": "Serwatka",
      "ingredient:en:whey-powder": "Serwatka w proszku",
      "ingredient:en:casein": "Kazeina",
      "ingredient:en:milk-powder": "Mleko w proszku",
      "ingredient:en:skimmed-milk-powder": "Odtłuszczone mleko w proszku",
      "ingredient:en:skimmed-milk": "Odtłuszczone mleko",
      "ingredient:en:whole-milk-powder": "Pełne mleko w proszku",
      "ingredient:en:lactose": "Laktoza",
      "ingredient:en:butter": "Masło",
      "ingredient:en:cream": "Śmietana",
      "ingredient:en:cheese": "Ser",
      "ingredient:en:egg": "Jajo",
      "ingredient:en:egg-white": "Białko jaja",
      "ingredient:en:egg-yolk": "Żółtko jaja",
      "ingredient:en:egg-powder": "Jaja w proszku",

      "cancel": "Anuluj",
      "didYouMean": "Czy chodziło o…",
      "unknownIngredient": "Nie rozpoznano składnika",
      "exactPhraseOnly":
          "„{name}” nie ma na naszej liście składników. Na etykietach będziemy szukać tylko tej dokładnej frazy, bez innych form, synonimów i literówek.",
      "addAnyway": "Dodaj mimo to",
      "exactPhraseLegend":
          "Nierozpoznane: na etykietach szukamy tylko dokładnej frazy.",
      "keepProfile": "Korzystaj z profilu na różnych urządzeniach",
      "continueGoogle": "Kontynuuj z Google",
      "continueApple": "Kontynuuj z Apple",
      "signInWithEmail": "Zaloguj się przez e-mail",
      "createWithEmail": "Utwórz konto przez e-mail",
      "createAccount": "Utwórz konto",
      "createAccountFailed": "Nie udało się utworzyć konta. Spróbuj ponownie.",
      "emailAlreadyUsed": "Ten adres e-mail jest już używany.",
      "emailAlreadyUsedGuest":
          "Ten adres e-mail ma już konto. Wybierz „Mam już konto”, aby się zalogować.",
      "signInExisting": "Mam już konto",
      "switchAccountTitle": "Zalogować się na istniejące konto?",
      "switchAccountBody":
          "Przełączysz się na profil i historię tego konta. Profil gościa i skany zapisane na tym telefonie nie zostaną do niego przeniesione i zostaną usunięte z telefonu. Aby je zachować, utwórz nowe konto.",
      "switchAccountConfirm": "Zaloguj się",
      "googleAccountExists":
          "To konto Google ma już profil. Zalogować się na nie?",
      "accountLinked": "Konto zostało połączone.",
      "linkEmailAccount": "Połącz konto przez e-mail",
      "email": "Adres e-mail",
      "password": "Hasło",
      "link": "Połącz konto",
      "accountLinkFailed": "Nie udało się połączyć konta. Spróbuj ponownie.",
      "authInvalidEmail": "Podaj prawidłowy adres e-mail.",
      "authWeakPassword": "Wybierz silniejsze hasło (co najmniej 6 znaków).",
      "authAlreadyUsed": "To konto jest już połączone z innym profilem.",
      "authCancelled": "Logowanie zostało anulowane.",
      "authUnavailable": "Ta metoda logowania jest niedostępna.",
      "authRecentLogin": "Zaloguj się ponownie, aby kontynuować.",
      "authTooManyRequests": "Zbyt wiele prób. Spróbuj ponownie później.",
      "restrictionResolveFailed":
          "Nie udało się sprawdzić składnika. Spróbuj ponownie.",
      "barcodeSource": "Kod kreskowy",
      "labelSource": "Zdjęcie etykiety",
      "done": "Gotowe",

      'startupFailed': 'Nie udało się wczytać profilu',
      'startupTimeout': 'Serwer nie odpowiada na czas. Spróbuj ponownie.',
      'startupAuthenticationFailed':
          'Nie udało się zweryfikować sesji. Spróbuj ponownie.',
      'networkUnavailable':
          'Nie można połączyć się z serwerem. Sprawdź połączenie i spróbuj ponownie.',
      'scanTimeout':
          'Operacja trwa zbyt długo. Spróbuj ponownie lub wpisz składniki ręcznie.',
      'permissionDenied':
          'Odmówiono dostępu do aparatu lub zdjęć. Włącz dostęp w ustawieniach.',
      'unreadableImage':
          'Nie znaleziono czytelnego tekstu. Zrób wyraźniejsze zdjęcie lub wpisz składniki ręcznie.',
      'authenticationFailed':
          'Nie udało się zweryfikować sesji. Uruchom aplikację ponownie i spróbuj jeszcze raz.',
      'unexpectedFailure': 'Coś poszło nie tak. Spróbuj ponownie.',
      'selectingImage': 'Wybieranie zdjęcia…',
      'croppingImage': 'Kadrowanie zdjęcia…',
      'readingImage': 'Odczytywanie składników…',
      'analyzingLabel': 'Analizowanie składników…',
      'cancelReading': 'Anuluj odczyt',
      'retry': 'Spróbuj ponownie',
      'historyWarning': 'Nie udało się zsynchronizować historii skanów.',
      'ocrTimeout':
          'Odczyt zdjęcia trwał zbyt długo. Wybierz inne zdjęcie lub wpisz składniki ręcznie.',
      'appName': 'Skaner Alergenów',
      'continue': 'Dalej',
      'onboardingTitle': 'Utwórz profil bezpieczeństwa',
      'adultConsent': 'Potwierdzam, że mam co najmniej 18 lat.',
      'healthConsent':
          'Wyraźnie zgadzam się na przetwarzanie danych o alergiach i nietolerancjach w celu sprawdzania produktów.',
      'guardianConsent':
          'Jestem rodzicem lub opiekunem prawnym, jeśli profil dotyczy dziecka.',
      'household': 'Domownicy',
      'householdHint':
          'Dodaj osoby, dla których robisz zakupy lub gotujesz. Każda ma własne alergeny.',
      'addPerson': 'Dodaj osobę',
      'householdFull': 'W gospodarstwie może być maksymalnie 8 osób.',
      'relationSelf': 'Ty',
      'relationPartner': 'Partner(ka)',
      'relationChild': 'Dziecko',
      'relationOther': 'Inna osoba',
      'ownProfileFor': 'Twój profil jest dla',
      'partner': 'Partner(ka)',
      'otherPerson': 'Ktoś inny',
      'whoIsThis': 'Kim jest ta osoba?',
      'personName': 'Imię',
      'yourName': 'Twoje imię',
      'nameRequired': 'Wymagane',
      'newPerson': 'Nowa osoba',
      'editPerson': 'Edytuj osobę',
      'savePerson': 'Zapisz osobę',
      'removePerson': 'Usuń osobę',
      'confirmRemovePerson':
          'Usunąć {name} z domowników? Produkty nie będą już sprawdzane pod kątem tych alergenów.',
      'noAllergensSelected': 'Nie wybrano jeszcze alergenów',
      'checkingFor': 'Sprawdzam dla',
      'everyone': 'Wszyscy',
      'change': 'Zmień',
      'whoWillEat': 'Kto będzie to jeść?',
      'whoWillEatHint':
          'Produkty są sprawdzane pod kątem alergenów wszystkich wybranych osób.',
      'addFamilyMember': 'Dodaj członka rodziny',
      'checkedFor': 'Sprawdzono dla',
      'notSafeFor': 'Konflikt dla: {names}',
      'checkFor': 'Sprawdź uważnie dla: {names}',
      'safeForAll': 'Brak konfliktów dla wybranych osób',
      'affects': 'Dotyczy',
      'checkingForScan': 'Sprawdzam dla: {names}',
      'profileTitle': 'Profil bezpieczeństwa',
      'self': 'Ja',
      'child': 'Dziecko',
      'alias': 'Nazwa profilu',
      'euAllergens': 'Alergeny regulowane w UE',
      'customAvoids': 'Inne składniki do unikania',
      'customHint': 'Dodaj jeden składnik',
      'add': 'Dodaj',
      'saveProfile': 'Zapisz profil',
      'home': 'Start',
      'backToHome': 'Wróć do strony głównej',
      'history': 'Historia',
      'profile': 'Profil',
      'scanBarcode': 'Skanuj kod kreskowy',
      'scanLabel': 'Skanuj listę składników',
      'recentScans': 'Ostatnie skany',
      'viewAllScans': 'Zobacz wszystkie',
      'noScans': 'Brak skanów.',
      'searchHistory': 'Szukaj w historii',
      'lastThirtyDays': 'Ostatnie 30 dni',
      'noMatchingScans': 'Brak skanów pasujących do filtrów.',
      'barcodeTitle': 'Skaner kodu kreskowego',
      'barcodeNumber': 'Numer kodu kreskowego',
      'useCode': 'Sprawdź kod',
      'invalidBarcode': 'Wpisz pełny numer wydrukowany pod kodem kreskowym.',
      'scanAgain': 'Skanuj ponownie',
      'ingredientsInstead': 'Zeskanuj składniki',
      'labelTitle': 'Skaner składników',
      'takePhoto': 'Zrób zdjęcie',
      'addPhoto': 'Dodaj zdjęcie',
      'unjoinedPhotoGuidance':
          'Sprawdź kolejność części tekstu przed potwierdzeniem.',
      'gallery': 'Wybierz zdjęcie',
      'imageRequestInProgress': 'Aparat jest już otwierany. Zaczekaj chwilę.',
      'imagePermissionDenied':
          'Odmówiono dostępu do aparatu lub zdjęć. Włącz go w ustawieniach urządzenia.',
      'imageCaptureFailed': 'Nie udało się otworzyć zdjęcia. Spróbuj ponownie.',
      'ocrReview': 'Sprawdź tekst do analizy',
      'analyzedText': 'Tekst etykiety użyty w analizie',
      'possibleReading': 'Możliwy odczyt',
      'completeConfirm':
          'Tekst został porównany z etykietą i zawiera pełny skład oraz wszystkie informacje „może zawierać”.',
      'analyze': 'Analizuj składniki',
      'manualEntry': 'Wpisz ręcznie',
      'processing': 'Przetwarzanie…',
      'resultTitle': 'Wynik skanowania',
      'danger': 'Wykryto konflikt',
      'caution': 'Wymagane sprawdzenie',
      'noConflict': 'Nie wykryto konfliktów z profilem',
      'inconclusive': 'Nie można określić',
      'mainIngredient': 'Główny skład',
      'traceStatement': 'Możliwe śladowe ilości',
      'disclaimer':
          'Przed spożyciem produktu zawsze sprawdź etykietę na opakowaniu.',
      'repeatScan': 'Powtórz skan',
      'reportResult': 'Zgłoś nieprawidłowy wynik',
      'feedbackHint': 'Co wygląda nieprawidłowo?',
      'feedbackSent': 'Dziękujemy. Zgłoszenie zostało wysłane.',
      'send': 'Wyślij',
      'delete': 'Usuń',
      'deleteAll': 'Usuń całą historię',
      'privacy': 'Prywatność i dane',
      'account': 'Konto',
      'guestAccount': 'Gość',
      'guestAccountHint':
          'Twój profil jest zapisany tylko dla tej instalacji. Załóż konto, aby go zachować po ponownej instalacji aplikacji lub na nowym telefonie.',
      'localGuestHint': 'Twój profil jest zapisany tylko na tym urządzeniu.',
      'signInMethod': 'Sposób logowania',
      'methodEmail': 'E-mail i hasło',
      'methodGoogle': 'Google',
      'methodApple': 'Apple',
      'memberSince': 'Konto założone',
      'changePassword': 'Zmień hasło',
      'passwordResetConfirm':
          'Wyślemy link do ustawienia nowego hasła na adres {email}.',
      'passwordResetSent':
          'Sprawdź skrzynkę {email} — wysłaliśmy link do ustawienia nowego hasła.',
      'passwordResetFailed':
          'Nie udało się wysłać wiadomości. Spróbuj ponownie.',
      'forgotPassword': 'Nie pamiętasz hasła?',
      'signInHint': 'Wpisz adres e-mail i hasło swojego konta.',
      'createAccountHint':
          'Profil i historia skanów zostaną zapisane na tym koncie. Hasło musi mieć co najmniej 6 znaków.',
      'passwordResetSentAny':
          'Jeśli {email} należy do konta, wysłaliśmy na ten adres link do ustawienia nowego hasła. Sprawdź skrzynkę i folder spam.',
      'deleteData': 'Usuń profil i dane lokalne',
      'exportData': 'Eksportuj moje dane',
      'copyExport': 'Kopiuj eksport',
      'confirmDelete': 'Trwale usunąć konto i wszystkie dane?',
      'language': 'Język',
      'editProfile': 'Edytuj profil',
    },
  };
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['pl', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}

extension AppLocalizationBuildContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
