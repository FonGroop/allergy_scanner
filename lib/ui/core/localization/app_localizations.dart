import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('pl'), Locale('en')];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String text(String key) =>
      (_values[locale.languageCode] ?? _values['en']!)[key] ?? key;

  static const _values = <String, Map<String, String>>{
    'en': {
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
          'Camera or photo access was denied. Enable it in iPhone Settings.',
      'imageCaptureFailed': 'The image could not be opened. Please try again.',
      'ocrReview': 'Review recognized text',
      'completeConfirm':
          'I confirm this includes the complete ingredients section and every “may contain” statement.',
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
          'Odmówiono dostępu do aparatu lub zdjęć. Włącz go w ustawieniach iPhone’a.',
      'imageCaptureFailed': 'Nie udało się otworzyć zdjęcia. Spróbuj ponownie.',
      'ocrReview': 'Sprawdź rozpoznany tekst',
      'completeConfirm':
          'Potwierdzam, że tekst zawiera pełny skład oraz wszystkie informacje „może zawierać”.',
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
