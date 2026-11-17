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

  String scanSource(ScanSource source) => text(switch (source) {
    ScanSource.barcode => 'barcodeSource',
    ScanSource.labelOcr => 'labelSource',
    ScanSource.manual => 'manualEntry',
  });

  String productSource(String source) => switch (source) {
    'Local analysis' || 'Local rules' => text('localAnalysis'),
    'Offline' => text('offlineSource'),
    _ => source,
  };

  static const _values = <String, Map<String, String>>{
    'en': {
      'connectForSetup':
          'Connect to the internet once to set up label scanning.',
      'savedProfile': 'Profile saved on this phone',
      'onThisDevice': 'On this device',
      'onlineHistory': 'Online history',
      'exportDeviceData': 'Export data from this phone',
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
      'spellingMatchReview':
          'The spelling may contain an error. Check the original label to confirm this ingredient.',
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
      "confirmRestriction": "Confirm the matching restriction",
      "keepProfile": "Keep this profile across devices",
      "linkAccountBody":
          "Link your guest account to keep your existing profile and scan history.",
      "continueGoogle": "Continue with Google",
      "continueApple": "Continue with Apple",
      "useEmailPassword": "Use email and password",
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
      "authUnavailable":
          "This sign-in method is unavailable in this app configuration.",
      "authRecentLogin": "Please sign in again before continuing.",
      "authTooManyRequests": "Too many attempts. Please try again later.",
      "restrictionResolveFailed":
          "Could not check this ingredient. Please try again.",
      "lowOcrQuality": "The recognized text quality was too low.",
      "incompleteLabel": "The full ingredients area was not available.",
      "missingProductData":
          "The product database does not contain complete ingredient data.",
      "serviceUnavailable": "The analysis service is temporarily unavailable.",
      "unresolvedIngredient":
          "At least one ingredient could not be resolved reliably.",
      "barcodeSource": "Barcode",
      "labelSource": "Label photo",
      "localAnalysis": "Ingredient analysis",
      "offlineSource": "Offline",
      "ingredientsHint": "Ingredients…",
      "torch": "Flashlight",
      "done": "Done",
      "original": "Original",

      'startupFailed': 'Could not load your profile',
      'startupTimeout':
          'The server is taking too long to respond. Please try again.',
      'startupAuthenticationFailed':
          'Your session could not be verified. Try again. If this continues, contact support.',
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
      'historyWarning':
          'History could not be synchronized. Your current result is still available.',
      'ocrTimeout':
          'Reading the photo took too long. Try another photo or enter ingredients manually.',
      'appName': 'Allergy Scanner',
      'continue': 'Continue',
      'onboardingTitle': 'Check products against one safety profile',
      'onboardingBody':
          'The app supports your label check. It never replaces the package label or medical advice.',
      'adultConsent': 'I confirm that I am at least 18 years old.',
      'healthConsent':
          'I explicitly consent to processing allergy and intolerance data for product checks.',
      'guardianConsent':
          'I am the parent or legal guardian if this profile represents a child.',
      'profileTitle': 'Safety profile',
      'self': 'Myself',
      'child': 'A child',
      'alias': 'Profile alias',
      'aliasHint': 'For example: Me or Child A',
      'euAllergens': 'EU regulated allergens',
      'customAvoids': 'Other ingredients to avoid',
      'customAvoidHelp':
          'Known ingredients match in Polish and English. For other ingredients, add each language spelling separately.',
      'customHint': 'Add one ingredient',
      'add': 'Add',
      'saveProfile': 'Save profile',
      'home': 'Home',
      'history': 'History',
      'profile': 'Profile',
      'scanProduct': 'Scan a product',
      'scanBarcode': 'Scan barcode',
      'scanLabel': 'Scan ingredient label',
      'profileSummary': 'Active restrictions',
      'recentScans': 'Recent scans',
      'noScans': 'No scans yet.',
      'searchHistory': 'Search history',
      'lastThirtyDays': 'Last 30 days',
      'noMatchingScans': 'No scans match these filters.',
      'barcodeTitle': 'Barcode scanner',
      'barcodeGuidance': 'Align an EAN or UPC barcode inside the frame.',
      'barcodeNumber': 'Barcode number',
      'useCode': 'Check barcode',
      'invalidBarcode':
          'Enter a valid EAN/UPC barcode with a correct check digit.',
      'scanAgain': 'Scan again',
      'ingredientsInstead': 'Scan ingredients instead',
      'labelTitle': 'Ingredient scanner',
      'takePhoto': 'Take photo',
      'gallery': 'Gallery',
      'imageRequestInProgress': 'The camera is already opening. Please wait.',
      'imagePermissionDenied':
          'Camera or photo access was denied. Enable it in Settings.',
      'imageCaptureFailed': 'The image could not be opened. Please try again.',
      'ocrReview': 'Review recognized text',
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
          'This app is only an aid. Always verify the current physical label before consuming the product.',
      'scanAnother': 'Scan another product',
      'repeatScan': 'Repeat scan',
      'reportResult': 'Report an incorrect result',
      'feedbackHint': 'What appears incorrect?',
      'feedbackSent': 'Thank you. The report was sent.',
      'send': 'Send',
      'delete': 'Delete',
      'deleteAll': 'Delete all history',
      'privacy': 'Privacy and account',
      'deleteData': 'Delete profile and local data',
      'exportData': 'Export my data',
      'copyExport': 'Copy export',
      'confirmDelete': 'Permanently delete the account and all data?',
      'language': 'Language',
      'editProfile': 'Edit profile',
      'offlineResult': 'A connection is required to finish barcode analysis.',
    },
    'pl': {
      'connectForSetup':
          'Połącz się raz z internetem, aby skonfigurować skanowanie etykiet.',
      'savedProfile': 'Profil zapisany na tym telefonie',
      'onThisDevice': 'Na tym urządzeniu',
      'onlineHistory': 'Historia online',
      'exportDeviceData': 'Eksportuj dane z tego telefonu',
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
      'spellingMatchReview':
          'Pisownia może zawierać błąd. Sprawdź oryginalną etykietę, aby potwierdzić składnik.',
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
      "confirmRestriction": "Potwierdź pasujące ograniczenie",
      "keepProfile": "Korzystaj z profilu na różnych urządzeniach",
      "linkAccountBody":
          "Połącz konto gościa, aby zachować profil i historię skanowania.",
      "continueGoogle": "Kontynuuj z Google",
      "continueApple": "Kontynuuj z Apple",
      "useEmailPassword": "Użyj adresu e-mail i hasła",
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
      "authUnavailable":
          "Ta metoda logowania jest niedostępna w tej konfiguracji aplikacji.",
      "authRecentLogin": "Zaloguj się ponownie, aby kontynuować.",
      "authTooManyRequests": "Zbyt wiele prób. Spróbuj ponownie później.",
      "restrictionResolveFailed":
          "Nie udało się sprawdzić składnika. Spróbuj ponownie.",
      "lowOcrQuality": "Jakość rozpoznanego tekstu była zbyt niska.",
      "incompleteLabel": "Pełna lista składników była niedostępna.",
      "missingProductData":
          "Baza produktów nie zawiera pełnych danych o składnikach.",
      "serviceUnavailable": "Usługa analizy jest chwilowo niedostępna.",
      "unresolvedIngredient":
          "Nie udało się wiarygodnie rozpoznać co najmniej jednego składnika.",
      "barcodeSource": "Kod kreskowy",
      "labelSource": "Zdjęcie etykiety",
      "localAnalysis": "Analiza składników",
      "offlineSource": "Bez połączenia",
      "ingredientsHint": "Składniki…",
      "torch": "Latarka",
      "done": "Gotowe",
      "original": "Oryginał",

      'startupFailed': 'Nie udało się wczytać profilu',
      'startupTimeout': 'Serwer nie odpowiada na czas. Spróbuj ponownie.',
      'startupAuthenticationFailed':
          'Nie udało się zweryfikować sesji. Spróbuj ponownie. Jeśli problem się powtarza, skontaktuj się z pomocą techniczną.',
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
      'historyWarning':
          'Nie udało się zsynchronizować historii. Bieżący wynik jest nadal dostępny.',
      'ocrTimeout':
          'Odczyt zdjęcia trwał zbyt długo. Wybierz inne zdjęcie lub wpisz składniki ręcznie.',
      'appName': 'Skaner Alergenów',
      'continue': 'Dalej',
      'onboardingTitle':
          'Sprawdzaj produkty względem jednego profilu bezpieczeństwa',
      'onboardingBody':
          'Aplikacja wspiera sprawdzanie etykiety. Nie zastępuje etykiety produktu ani porady medycznej.',
      'adultConsent': 'Potwierdzam, że mam co najmniej 18 lat.',
      'healthConsent':
          'Wyraźnie zgadzam się na przetwarzanie danych o alergiach i nietolerancjach w celu sprawdzania produktów.',
      'guardianConsent':
          'Jestem rodzicem lub opiekunem prawnym, jeśli profil dotyczy dziecka.',
      'profileTitle': 'Profil bezpieczeństwa',
      'self': 'Ja',
      'child': 'Dziecko',
      'alias': 'Nazwa profilu',
      'aliasHint': 'Na przykład: Ja lub Dziecko A',
      'euAllergens': 'Alergeny regulowane w UE',
      'customAvoids': 'Inne składniki do unikania',
      'customAvoidHelp':
          'Znane składniki są rozpoznawane po polsku i angielsku. Inne składniki dodaj osobno w każdej wersji językowej.',
      'customHint': 'Dodaj jeden składnik',
      'add': 'Dodaj',
      'saveProfile': 'Zapisz profil',
      'home': 'Start',
      'history': 'Historia',
      'profile': 'Profil',
      'scanProduct': 'Zeskanuj produkt',
      'scanBarcode': 'Skanuj kod kreskowy',
      'scanLabel': 'Skanuj listę składników',
      'profileSummary': 'Aktywne ograniczenia',
      'recentScans': 'Ostatnie skany',
      'noScans': 'Brak skanów.',
      'searchHistory': 'Szukaj w historii',
      'lastThirtyDays': 'Ostatnie 30 dni',
      'noMatchingScans': 'Brak skanów pasujących do filtrów.',
      'barcodeTitle': 'Skaner kodu kreskowego',
      'barcodeGuidance': 'Umieść kod EAN lub UPC wewnątrz ramki.',
      'barcodeNumber': 'Numer kodu kreskowego',
      'useCode': 'Sprawdź kod',
      'invalidBarcode':
          'Wpisz prawidłowy kod EAN/UPC z poprawną cyfrą kontrolną.',
      'scanAgain': 'Skanuj ponownie',
      'ingredientsInstead': 'Zeskanuj składniki',
      'labelTitle': 'Skaner składników',
      'takePhoto': 'Zrób zdjęcie',
      'gallery': 'Galeria',
      'imageRequestInProgress': 'Aparat jest już otwierany. Zaczekaj chwilę.',
      'imagePermissionDenied':
          'Odmówiono dostępu do aparatu lub zdjęć. Włącz go w ustawieniach urządzenia.',
      'imageCaptureFailed': 'Nie udało się otworzyć zdjęcia. Spróbuj ponownie.',
      'ocrReview': 'Sprawdź rozpoznany tekst',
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
          'Aplikacja ma charakter pomocniczy. Zawsze sprawdź aktualną etykietę przed spożyciem produktu.',
      'scanAnother': 'Zeskanuj kolejny produkt',
      'repeatScan': 'Powtórz skan',
      'reportResult': 'Zgłoś nieprawidłowy wynik',
      'feedbackHint': 'Co wygląda nieprawidłowo?',
      'feedbackSent': 'Dziękujemy. Zgłoszenie zostało wysłane.',
      'send': 'Wyślij',
      'delete': 'Usuń',
      'deleteAll': 'Usuń całą historię',
      'privacy': 'Prywatność i konto',
      'deleteData': 'Usuń profil i dane lokalne',
      'exportData': 'Eksportuj moje dane',
      'copyExport': 'Kopiuj eksport',
      'confirmDelete': 'Trwale usunąć konto i wszystkie dane?',
      'language': 'Język',
      'editProfile': 'Edytuj profil',
      'offlineResult': 'Do zakończenia analizy kodu wymagane jest połączenie.',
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
