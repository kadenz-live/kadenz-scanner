import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Kadenz Scanner'**
  String get appTitle;

  /// No description provided for @settingsLicenses.
  ///
  /// In de, this message translates to:
  /// **'Open-Source-Lizenzen'**
  String get settingsLicenses;

  /// No description provided for @loginEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get loginEmail;

  /// No description provided for @loginPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get loginPassword;

  /// No description provided for @loginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginButton;

  /// No description provided for @scannerManualEntryTitle.
  ///
  /// In de, this message translates to:
  /// **'Code manuell eingeben'**
  String get scannerManualEntryTitle;

  /// No description provided for @scannerManualEntryHelp.
  ///
  /// In de, this message translates to:
  /// **'Aufgedruckten Code (TIX-XXXXXXXX) eingeben und auf Prüfen tippen.'**
  String get scannerManualEntryHelp;

  /// No description provided for @scannerManualEntryHint.
  ///
  /// In de, this message translates to:
  /// **'TIX-XXXXXXXX'**
  String get scannerManualEntryHint;

  /// No description provided for @scannerManualEntryCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get scannerManualEntryCancel;

  /// No description provided for @scannerManualEntryValidate.
  ///
  /// In de, this message translates to:
  /// **'Prüfen'**
  String get scannerManualEntryValidate;

  /// No description provided for @manifestRejectionSignatureInvalid.
  ///
  /// In de, this message translates to:
  /// **'Sie wurde unterwegs verändert. Lade sie noch mal.'**
  String get manifestRejectionSignatureInvalid;

  /// No description provided for @manifestRejectionSignatureMissing.
  ///
  /// In de, this message translates to:
  /// **'Ihr fehlt die Unterschrift von Kadenz. Lade sie noch mal.'**
  String get manifestRejectionSignatureMissing;

  /// No description provided for @manifestRejectionSignatureUnknownKey.
  ///
  /// In de, this message translates to:
  /// **'Diese App ist zu alt dafür. Hol Dir das Update.'**
  String get manifestRejectionSignatureUnknownKey;

  /// No description provided for @manifestRejectionMalformed.
  ///
  /// In de, this message translates to:
  /// **'Sie ist nicht lesbar. Lade sie noch mal.'**
  String get manifestRejectionMalformed;

  /// No description provided for @manifestRejectionWrongEvent.
  ///
  /// In de, this message translates to:
  /// **'Sie gehört zu einem anderen Event. Lade sie noch mal.'**
  String get manifestRejectionWrongEvent;

  /// No description provided for @offlineManifestUnverified.
  ///
  /// In de, this message translates to:
  /// **'Ob die Ticketliste echt ist, prüft diese App noch nicht. Du kannst trotzdem scannen.'**
  String get offlineManifestUnverified;

  /// No description provided for @buildRefused.
  ///
  /// In de, this message translates to:
  /// **'Diese Version der App ist nicht sicher und startet nicht. Hol Dir das Update.'**
  String get buildRefused;

  /// No description provided for @fieldMissing.
  ///
  /// In de, this message translates to:
  /// **'Hier fehlt noch was.'**
  String get fieldMissing;

  /// No description provided for @stripHeld.
  ///
  /// In de, this message translates to:
  /// **'Antwort bleibt. Tipp zum Schließen.'**
  String get stripHeld;

  /// No description provided for @searchAdmitted.
  ///
  /// In de, this message translates to:
  /// **'JA, drin seit {time} Uhr'**
  String searchAdmitted(String time);

  /// No description provided for @searchCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Treffer} other{{count} Treffer}}'**
  String searchCount(int count);

  /// No description provided for @moreReloadHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen lädt neu.'**
  String get moreReloadHint;

  /// No description provided for @moreListLoaded.
  ///
  /// In de, this message translates to:
  /// **'Ticketliste geladen.'**
  String get moreListLoaded;

  /// No description provided for @splashLabel.
  ///
  /// In de, this message translates to:
  /// **'Kadenz Einlasskontrolle'**
  String get splashLabel;

  /// No description provided for @back.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @gotIt.
  ///
  /// In de, this message translates to:
  /// **'Alles klar'**
  String get gotIt;

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Lädt'**
  String get loading;

  /// No description provided for @signOut.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get signOut;

  /// No description provided for @loginHeadline.
  ///
  /// In de, this message translates to:
  /// **'Wer macht\ndie Tür?'**
  String get loginHeadline;

  /// No description provided for @loginLead.
  ///
  /// In de, this message translates to:
  /// **'Melde Dich mit Deinem Account bei Kadenz an.'**
  String get loginLead;

  /// No description provided for @loginShow.
  ///
  /// In de, this message translates to:
  /// **'Zeigen'**
  String get loginShow;

  /// No description provided for @loginHide.
  ///
  /// In de, this message translates to:
  /// **'Verbergen'**
  String get loginHide;

  /// No description provided for @loginForgot.
  ///
  /// In de, this message translates to:
  /// **'Passwort vergessen'**
  String get loginForgot;

  /// No description provided for @loginForgotBody.
  ///
  /// In de, this message translates to:
  /// **'Setz es auf kadenz.live zurück. Danach meldest Du Dich hier an.'**
  String get loginForgotBody;

  /// No description provided for @loginWrong.
  ///
  /// In de, this message translates to:
  /// **'E-Mail oder Passwort stimmt nicht.'**
  String get loginWrong;

  /// No description provided for @loginNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Zum Anmelden brauchst Du Netz.'**
  String get loginNoNetwork;

  /// No description provided for @loginFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Anmelden hat nicht geklappt. Versuch es noch mal.'**
  String get loginFailed;

  /// No description provided for @loginTooMany.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Versuche. Warte kurz.'**
  String get loginTooMany;

  /// No description provided for @loginLocked.
  ///
  /// In de, this message translates to:
  /// **'Dein Account ist gerade gesperrt. Schau in Deine Mails.'**
  String get loginLocked;

  /// No description provided for @codeHeadline.
  ///
  /// In de, this message translates to:
  /// **'Noch sechs Ziffern.'**
  String get codeHeadline;

  /// No description provided for @codeLead.
  ///
  /// In de, this message translates to:
  /// **'Sie stehen in Deiner Authenticator-App. Nach der letzten geht es von allein weiter.'**
  String get codeLead;

  /// No description provided for @codeFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Code mit sechs Ziffern'**
  String get codeFieldLabel;

  /// No description provided for @codeOtherWay.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungscode nehmen'**
  String get codeOtherWay;

  /// No description provided for @codeWrong.
  ///
  /// In de, this message translates to:
  /// **'Der Code stimmt nicht. Nimm den neuen aus der App.'**
  String get codeWrong;

  /// No description provided for @codeExpired.
  ///
  /// In de, this message translates to:
  /// **'Das hat zu lange gedauert. Gib Dein Passwort noch mal ein.'**
  String get codeExpired;

  /// No description provided for @codeUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Deine Authenticator-App passt nicht mehr. Richte sie auf kadenz.live neu ein.'**
  String get codeUnreadable;

  /// No description provided for @recoveryHeadline.
  ///
  /// In de, this message translates to:
  /// **'Dein Wiederherstellungscode.'**
  String get recoveryHeadline;

  /// No description provided for @recoveryLead.
  ///
  /// In de, this message translates to:
  /// **'Jeder geht nur einmal.'**
  String get recoveryLead;

  /// No description provided for @recoveryLabel.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungscode'**
  String get recoveryLabel;

  /// No description provided for @recoveryConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get recoveryConfirm;

  /// No description provided for @recoveryUseApp.
  ///
  /// In de, this message translates to:
  /// **'Code aus der App nehmen'**
  String get recoveryUseApp;

  /// No description provided for @passkeyHeadline.
  ///
  /// In de, this message translates to:
  /// **'Passkeys gehen hier noch nicht.'**
  String get passkeyHeadline;

  /// No description provided for @passkeyBody.
  ///
  /// In de, this message translates to:
  /// **'Richte auf kadenz.live eine Authenticator-App ein. Dann kannst Du Dich hier anmelden.'**
  String get passkeyBody;

  /// No description provided for @reloginHeadline.
  ///
  /// In de, this message translates to:
  /// **'Melde Dich\nnoch mal an.'**
  String get reloginHeadline;

  /// No description provided for @reloginLead.
  ///
  /// In de, this message translates to:
  /// **'Du bist abgemeldet. Eine Anmeldung hält 24 Stunden.'**
  String get reloginLead;

  /// No description provided for @reloginWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person ist noch nicht nachgetragen. Das macht die App nach dem Anmelden.} other{{count} Leute sind noch nicht nachgetragen. Das macht die App nach dem Anmelden.}}'**
  String reloginWaiting(int count);

  /// No description provided for @reloginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden und weiterscannen'**
  String get reloginButton;

  /// No description provided for @sessionHeadline.
  ///
  /// In de, this message translates to:
  /// **'Melde Dich\nnoch mal an.'**
  String get sessionHeadline;

  /// No description provided for @sessionBody.
  ///
  /// In de, this message translates to:
  /// **'Um {time} Uhr bist Du sonst abgemeldet, mitten im Einlass. Eine Anmeldung hält 24 Stunden.'**
  String sessionBody(String time);

  /// No description provided for @sessionNow.
  ///
  /// In de, this message translates to:
  /// **'Noch mal anmelden'**
  String get sessionNow;

  /// No description provided for @sessionLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get sessionLater;

  /// No description provided for @eventsHeadline.
  ///
  /// In de, this message translates to:
  /// **'Wo stehst Du\nheute?'**
  String get eventsHeadline;

  /// No description provided for @eventsToday.
  ///
  /// In de, this message translates to:
  /// **'Heute, {date}'**
  String eventsToday(String date);

  /// No description provided for @eventsEarlier.
  ///
  /// In de, this message translates to:
  /// **'Früher begonnen'**
  String get eventsEarlier;

  /// No description provided for @eventsLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get eventsLater;

  /// No description provided for @eventVenueTime.
  ///
  /// In de, this message translates to:
  /// **'{venue}, {time} Uhr'**
  String eventVenueTime(String venue, String time);

  /// No description provided for @eventTime.
  ///
  /// In de, this message translates to:
  /// **'{time} Uhr'**
  String eventTime(String time);

  /// No description provided for @eventTickets.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Ticket} other{{count} Tickets}}'**
  String eventTickets(int count);

  /// No description provided for @dateLong.
  ///
  /// In de, this message translates to:
  /// **'EEEE, d. MMMM'**
  String get dateLong;

  /// No description provided for @dateShort.
  ///
  /// In de, this message translates to:
  /// **'EEE, d. MMMM'**
  String get dateShort;

  /// No description provided for @eventsNoneHeadline.
  ///
  /// In de, this message translates to:
  /// **'Noch keine\nTür für Dich.'**
  String get eventsNoneHeadline;

  /// No description provided for @eventsNoneBody.
  ///
  /// In de, this message translates to:
  /// **'Du bist bei keinem Event für den Einlass eingetragen. Das machen die Veranstalter.'**
  String get eventsNoneBody;

  /// No description provided for @eventsNoneTell.
  ///
  /// In de, this message translates to:
  /// **'Gib ihnen diese E-Mail-Adresse:'**
  String get eventsNoneTell;

  /// No description provided for @eventsReload.
  ///
  /// In de, this message translates to:
  /// **'Noch mal nachsehen'**
  String get eventsReload;

  /// No description provided for @eventsStored.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Das sind die Events vom letzten Mal.'**
  String get eventsStored;

  /// No description provided for @eventsNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz.'**
  String get eventsNoNetwork;

  /// No description provided for @eventsNoAnswer.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht.'**
  String get eventsNoAnswer;

  /// No description provided for @scannerOfTotal.
  ///
  /// In de, this message translates to:
  /// **'von {total} drin'**
  String scannerOfTotal(int total);

  /// No description provided for @scannerCountLabel.
  ///
  /// In de, this message translates to:
  /// **'{inside} von {total} drin'**
  String scannerCountLabel(int inside, int total);

  /// No description provided for @scannerTorch.
  ///
  /// In de, this message translates to:
  /// **'Licht'**
  String get scannerTorch;

  /// No description provided for @scannerNameOrCode.
  ///
  /// In de, this message translates to:
  /// **'Name oder Code'**
  String get scannerNameOrCode;

  /// No description provided for @scannerNameNeedsNetwork.
  ///
  /// In de, this message translates to:
  /// **'Suche nur mit Netz'**
  String get scannerNameNeedsNetwork;

  /// No description provided for @scannerMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get scannerMore;

  /// No description provided for @scannerHint.
  ///
  /// In de, this message translates to:
  /// **'Halt das Ticket vor die Kamera.'**
  String get scannerHint;

  /// No description provided for @scannerChecking.
  ///
  /// In de, this message translates to:
  /// **'Wird geprüft'**
  String get scannerChecking;

  /// No description provided for @offlineTitle.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Scann einfach weiter.'**
  String get offlineTitle;

  /// No description provided for @offlineWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Die App merkt sich, wen Du einlässt.} =1{Die App trägt 1 Person später nach.} other{Die App trägt {count} Leute später nach.}}'**
  String offlineWaiting(int count);

  /// No description provided for @offlineNoList.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz, keine Ticketliste. Such Dir kurz Netz.'**
  String get offlineNoList;

  /// No description provided for @backTitle.
  ///
  /// In de, this message translates to:
  /// **'Netz ist wieder da.'**
  String get backTitle;

  /// No description provided for @backSending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Scann weiter. Die App trägt 1 Person nach.} other{Scann weiter. Die App trägt {count} Leute nach.}}'**
  String backSending(int count);

  /// No description provided for @cameraDenied.
  ///
  /// In de, this message translates to:
  /// **'Die App darf die Kamera nicht benutzen.'**
  String get cameraDenied;

  /// No description provided for @cameraDeniedHint.
  ///
  /// In de, this message translates to:
  /// **'Erlaub die Kamera in den Einstellungen des Handys.'**
  String get cameraDeniedHint;

  /// No description provided for @cameraUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Keine Kamera gefunden.'**
  String get cameraUnsupported;

  /// No description provided for @cameraError.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera geht gerade nicht.'**
  String get cameraError;

  /// No description provided for @cameraFaultHint.
  ///
  /// In de, this message translates to:
  /// **'Nimm den Knopf unten.'**
  String get cameraFaultHint;

  /// No description provided for @cameraRetry.
  ///
  /// In de, this message translates to:
  /// **'Noch mal versuchen'**
  String get cameraRetry;

  /// No description provided for @verdictYes.
  ///
  /// In de, this message translates to:
  /// **'JA'**
  String get verdictYes;

  /// No description provided for @verdictAlreadyIn.
  ///
  /// In de, this message translates to:
  /// **'SCHON\nDRIN'**
  String get verdictAlreadyIn;

  /// No description provided for @verdictOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'FALSCHES\nEVENT'**
  String get verdictOtherEvent;

  /// No description provided for @verdictOtherDay.
  ///
  /// In de, this message translates to:
  /// **'FALSCHER\nTAG'**
  String get verdictOtherDay;

  /// No description provided for @verdictNotValid.
  ///
  /// In de, this message translates to:
  /// **'UNGÜLTIG'**
  String get verdictNotValid;

  /// No description provided for @verdictNoTicket.
  ///
  /// In de, this message translates to:
  /// **'KEIN\nTICKET'**
  String get verdictNoTicket;

  /// No description provided for @verdictNotChecked.
  ///
  /// In de, this message translates to:
  /// **'NICHT\nGEPRÜFT'**
  String get verdictNotChecked;

  /// No description provided for @verdictNotInList.
  ///
  /// In de, this message translates to:
  /// **'NICHT\nGEFUNDEN'**
  String get verdictNotInList;

  /// No description provided for @resultOnePerson.
  ///
  /// In de, this message translates to:
  /// **'1 Person'**
  String get resultOnePerson;

  /// No description provided for @resultTicketNumber.
  ///
  /// In de, this message translates to:
  /// **'Ticket {number}'**
  String resultTicketNumber(int number);

  /// No description provided for @resultHolderTicket.
  ///
  /// In de, this message translates to:
  /// **'{name}, Ticket {number}'**
  String resultHolderTicket(String name, int number);

  /// No description provided for @resultGuestOf.
  ///
  /// In de, this message translates to:
  /// **'Gast von {name}'**
  String resultGuestOf(String name);

  /// No description provided for @resultSince.
  ///
  /// In de, this message translates to:
  /// **'Seit {time} Uhr'**
  String resultSince(String time);

  /// No description provided for @detailOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'Das Ticket gilt nicht für {event}.'**
  String detailOtherEvent(String event);

  /// No description provided for @detailOtherDayFrom.
  ///
  /// In de, this message translates to:
  /// **'{event} beginnt am {date}.'**
  String detailOtherDayFrom(String event, String date);

  /// No description provided for @detailOtherDay.
  ///
  /// In de, this message translates to:
  /// **'{event} ist an einem anderen Tag.'**
  String detailOtherDay(String event);

  /// No description provided for @detailWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'Dieses Ticket gibt es nicht mehr.'**
  String get detailWithdrawn;

  /// No description provided for @detailCancelled.
  ///
  /// In de, this message translates to:
  /// **'Das Event ist abgesagt.'**
  String get detailCancelled;

  /// No description provided for @detailHeld.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Event gibt es gerade keinen Einlass. Frag bei den Veranstaltern.'**
  String get detailHeld;

  /// No description provided for @detailOver.
  ///
  /// In de, this message translates to:
  /// **'Das Event ist vorbei.'**
  String get detailOver;

  /// No description provided for @detailOutdatedCode.
  ///
  /// In de, this message translates to:
  /// **'Es gibt einen neueren Code.'**
  String get detailOutdatedCode;

  /// No description provided for @detailListInvalid.
  ///
  /// In de, this message translates to:
  /// **'Laut Ticketliste ungültig.'**
  String get detailListInvalid;

  /// No description provided for @detailNoTicket.
  ///
  /// In de, this message translates to:
  /// **'Der Code ist nicht von Kadenz.'**
  String get detailNoTicket;

  /// No description provided for @detailTypedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Den Code gibt es nicht. Vertippt?'**
  String get detailTypedUnknown;

  /// No description provided for @detailServerSilent.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht.'**
  String get detailServerSilent;

  /// No description provided for @detailNoList.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz, keine Ticketliste.'**
  String get detailNoList;

  /// No description provided for @detailListTooOld.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz, Ticketliste zu alt.'**
  String get detailListTooOld;

  /// No description provided for @detailNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Für das Event von eben bist Du nicht mehr eingetragen. Frag bei den Veranstaltern.'**
  String get detailNotAllowed;

  /// No description provided for @detailUnknownAnswer.
  ///
  /// In de, this message translates to:
  /// **'Die App versteht die Antwort nicht.'**
  String get detailUnknownAnswer;

  /// No description provided for @detailEventGone.
  ///
  /// In de, this message translates to:
  /// **'Das Event gibt es nicht mehr. Wähl unter „Mehr“ ein anderes.'**
  String get detailEventGone;

  /// No description provided for @detailCodeNeedsNetwork.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz kannst Du nur scannen.'**
  String get detailCodeNeedsNetwork;

  /// No description provided for @detailNotInList.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht erst nach {time} Uhr gebucht.'**
  String detailNotInList(String time);

  /// No description provided for @sayAlreadyIn.
  ///
  /// In de, this message translates to:
  /// **'„Mit dem Ticket ist schon jemand drin. Hast Du noch eins?“'**
  String get sayAlreadyIn;

  /// No description provided for @sayOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'„Das Ticket ist für ein anderes Event. Hast Du noch eins?“'**
  String get sayOtherEvent;

  /// No description provided for @sayOtherDayFrom.
  ///
  /// In de, this message translates to:
  /// **'„Dein Ticket gilt erst am {date}. Heute leider noch nicht.“'**
  String sayOtherDayFrom(String date);

  /// No description provided for @sayOtherDay.
  ///
  /// In de, this message translates to:
  /// **'„Dein Ticket ist leider für einen anderen Tag. Hast Du noch eins?“'**
  String get sayOtherDay;

  /// No description provided for @sayNotValid.
  ///
  /// In de, this message translates to:
  /// **'„Das Ticket gilt leider nicht. Schau bitte mal in Deine Mails.“'**
  String get sayNotValid;

  /// No description provided for @sayNoTicket.
  ///
  /// In de, this message translates to:
  /// **'„Der Code passt hier nicht. Hast Du die Mail mit dem Ticket?“'**
  String get sayNoTicket;

  /// No description provided for @sayNotChecked.
  ///
  /// In de, this message translates to:
  /// **'„Moment bitte, halt das Ticket noch kurz hin.“'**
  String get sayNotChecked;

  /// No description provided for @sayNotInList.
  ///
  /// In de, this message translates to:
  /// **'„Stell Dich bitte kurz an die Seite, ich frag nach.“'**
  String get sayNotInList;

  /// No description provided for @sayOldCode.
  ///
  /// In de, this message translates to:
  /// **'„Das ist ein alter Code. Hast Du eine neuere Mail?“'**
  String get sayOldCode;

  /// No description provided for @sayCancelled.
  ///
  /// In de, this message translates to:
  /// **'„Das Event ist leider abgesagt. Schau bitte in Deine Mails.“'**
  String get sayCancelled;

  /// No description provided for @sayBlocked.
  ///
  /// In de, this message translates to:
  /// **'„Gerade darf ich niemanden reinlassen. Ich frag kurz nach.“'**
  String get sayBlocked;

  /// No description provided for @noteRetrying.
  ///
  /// In de, this message translates to:
  /// **'Die App versucht es von allein weiter.'**
  String get noteRetrying;

  /// No description provided for @noteStamp.
  ///
  /// In de, this message translates to:
  /// **'Stempel auf der Hand? Dann rein.'**
  String get noteStamp;

  /// No description provided for @noteNotYet.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht einlassen. Scann noch mal.'**
  String get noteNotYet;

  /// No description provided for @noteScanAgain.
  ///
  /// In de, this message translates to:
  /// **'Scann noch mal.'**
  String get noteScanAgain;

  /// No description provided for @noteScanWithNetwork.
  ///
  /// In de, this message translates to:
  /// **'Frag bei den Veranstaltern. Sobald Netz da ist, scann noch mal.'**
  String get noteScanWithNetwork;

  /// No description provided for @noteCheckedWithList.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz geprüft, Stand {time} Uhr. Darum kein Name.'**
  String noteCheckedWithList(String time);

  /// No description provided for @stripNext.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Ticket hier ins Bild'**
  String get stripNext;

  /// No description provided for @stripKeep.
  ///
  /// In de, this message translates to:
  /// **'Ticket hier im Bild lassen'**
  String get stripKeep;

  /// No description provided for @countInside.
  ///
  /// In de, this message translates to:
  /// **'{count} drin'**
  String countInside(int count);

  /// No description provided for @searchBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück zum Scannen'**
  String get searchBack;

  /// No description provided for @searchHint.
  ///
  /// In de, this message translates to:
  /// **'Drei Buchstaben reichen.'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In de, this message translates to:
  /// **'Eingabe löschen'**
  String get searchClear;

  /// No description provided for @searchCheckCode.
  ///
  /// In de, this message translates to:
  /// **'Code prüfen'**
  String get searchCheckCode;

  /// No description provided for @searchLetIn.
  ///
  /// In de, this message translates to:
  /// **'Einlassen'**
  String get searchLetIn;

  /// No description provided for @searchLetInLabel.
  ///
  /// In de, this message translates to:
  /// **'{name}, Ticket {number} einlassen'**
  String searchLetInLabel(String name, int number);

  /// No description provided for @searchInSince.
  ///
  /// In de, this message translates to:
  /// **'drin seit {time} Uhr'**
  String searchInSince(String time);

  /// No description provided for @searchIn.
  ///
  /// In de, this message translates to:
  /// **'schon drin'**
  String get searchIn;

  /// No description provided for @searchNobody.
  ///
  /// In de, this message translates to:
  /// **'Niemand mit diesem Namen.'**
  String get searchNobody;

  /// No description provided for @searchAsk.
  ///
  /// In de, this message translates to:
  /// **'„Wer von Euch hat gebucht?“'**
  String get searchAsk;

  /// No description provided for @searchNobodyBody.
  ///
  /// In de, this message translates to:
  /// **'Alle Tickets einer Buchung laufen auf einen Namen. Der Code vom Ticket geht auch.'**
  String get searchNobodyBody;

  /// No description provided for @searchMore.
  ///
  /// In de, this message translates to:
  /// **'Es gibt mehr Treffer. Tipp mehr Buchstaben.'**
  String get searchMore;

  /// No description provided for @searchNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Versuch es noch mal, sobald Netz da ist.'**
  String get searchNoNetwork;

  /// No description provided for @searchNoAnswer.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht. Versuch es noch mal.'**
  String get searchNoAnswer;

  /// No description provided for @searchOtherDay.
  ///
  /// In de, this message translates to:
  /// **'Falscher Tag. Das Ticket gilt heute nicht.'**
  String get searchOtherDay;

  /// No description provided for @searchGone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Ticket gibt es nicht mehr. Such noch mal nach dem Namen.'**
  String get searchGone;

  /// No description provided for @searchFailed.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt. Versuch es noch mal.'**
  String get searchFailed;

  /// No description provided for @doublesPassed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 ist nachgetragen.} other{{count} sind nachgetragen.}}'**
  String doublesPassed(int count);

  /// No description provided for @doublesDouble.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 war doppelt.} other{{count} waren doppelt.}}'**
  String doublesDouble(int count);

  /// No description provided for @doublesRefused.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{{count} wurde abgelehnt.} other{{count} wurden abgelehnt.}}'**
  String doublesRefused(int count);

  /// No description provided for @doublesBody.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz wissen zwei Handys nichts voneinander. Wegen doppelter Tickets musst Du nichts tun.'**
  String get doublesBody;

  /// No description provided for @doublesRefusedBody.
  ///
  /// In de, this message translates to:
  /// **'Kadenz hat nicht alle Tickets angenommen. Die Leute sind aber schon durch die Tür. Sag den Veranstaltern Bescheid.'**
  String get doublesRefusedBody;

  /// No description provided for @doublesTicket.
  ///
  /// In de, this message translates to:
  /// **'Ticket …{suffix}'**
  String doublesTicket(String suffix);

  /// No description provided for @doublesOtherPhone.
  ///
  /// In de, this message translates to:
  /// **'{time} Uhr an einem anderen Handy'**
  String doublesOtherPhone(String time);

  /// No description provided for @doublesHere.
  ///
  /// In de, this message translates to:
  /// **'{time} Uhr hier'**
  String doublesHere(String time);

  /// No description provided for @reasonNotEligible.
  ///
  /// In de, this message translates to:
  /// **'Ungültig'**
  String get reasonNotEligible;

  /// No description provided for @reasonDoorClosed.
  ///
  /// In de, this message translates to:
  /// **'Falscher Tag'**
  String get reasonDoorClosed;

  /// No description provided for @reasonUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekanntes Ticket'**
  String get reasonUnknown;

  /// No description provided for @reasonOther.
  ///
  /// In de, this message translates to:
  /// **'Nicht angenommen'**
  String get reasonOther;

  /// No description provided for @keepScanning.
  ///
  /// In de, this message translates to:
  /// **'Weiterscannen'**
  String get keepScanning;

  /// No description provided for @moreRecent.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt'**
  String get moreRecent;

  /// No description provided for @moreRecentEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts.'**
  String get moreRecentEmpty;

  /// No description provided for @moreSounds.
  ///
  /// In de, this message translates to:
  /// **'So klingt es'**
  String get moreSounds;

  /// No description provided for @moreSoundNo.
  ///
  /// In de, this message translates to:
  /// **'NEIN'**
  String get moreSoundNo;

  /// No description provided for @moreDoor.
  ///
  /// In de, this message translates to:
  /// **'Einlass'**
  String get moreDoor;

  /// No description provided for @moreOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'Anderes Event'**
  String get moreOtherEvent;

  /// No description provided for @moreNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt: {value}'**
  String moreNow(String value);

  /// No description provided for @moreOtherCamera.
  ///
  /// In de, this message translates to:
  /// **'Andere Kamera'**
  String get moreOtherCamera;

  /// No description provided for @moreCameraBack.
  ///
  /// In de, this message translates to:
  /// **'hinten'**
  String get moreCameraBack;

  /// No description provided for @moreCameraFront.
  ///
  /// In de, this message translates to:
  /// **'vorne'**
  String get moreCameraFront;

  /// No description provided for @moreReady.
  ///
  /// In de, this message translates to:
  /// **'Geht auch ohne Netz'**
  String get moreReady;

  /// No description provided for @moreReadyDetail.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Ticket} other{{count} Tickets}} auf diesem Handy, Stand {time} Uhr'**
  String moreReadyDetail(int count, String time);

  /// No description provided for @moreNotReady.
  ///
  /// In de, this message translates to:
  /// **'Geht noch nicht ohne Netz'**
  String get moreNotReady;

  /// No description provided for @moreNotReadyDetail.
  ///
  /// In de, this message translates to:
  /// **'Tipp hier und lade die Ticketliste, solange Du Netz hast.'**
  String get moreNotReadyDetail;

  /// No description provided for @moreListRejected.
  ///
  /// In de, this message translates to:
  /// **'Neue Ticketliste abgelehnt. {reason}'**
  String moreListRejected(String reason);

  /// No description provided for @moreWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person ist noch nicht nachgetragen.} other{{count} Leute sind noch nicht nachgetragen.}}'**
  String moreWaiting(int count);

  /// No description provided for @signOutWaitingBody.
  ///
  /// In de, this message translates to:
  /// **'Noch sind nicht alle Leute nachgetragen. Nach dem Abmelden geht das erst, wenn Du Dich hier wieder mit diesem Account anmeldest.'**
  String get signOutWaitingBody;

  /// No description provided for @wayIn.
  ///
  /// In de, this message translates to:
  /// **'Rein'**
  String get wayIn;

  /// No description provided for @wayOut.
  ///
  /// In de, this message translates to:
  /// **'Raus'**
  String get wayOut;

  /// No description provided for @wayNow.
  ///
  /// In de, this message translates to:
  /// **'Richtung: {way}'**
  String wayNow(String way);

  /// No description provided for @verdictWentOut.
  ///
  /// In de, this message translates to:
  /// **'RAUS'**
  String get verdictWentOut;

  /// No description provided for @verdictJustLeft.
  ///
  /// In de, this message translates to:
  /// **'GERADE\nERST RAUS'**
  String get verdictJustLeft;

  /// No description provided for @verdictAlreadyOut.
  ///
  /// In de, this message translates to:
  /// **'SCHON\nDRAUSSEN'**
  String get verdictAlreadyOut;

  /// No description provided for @verdictNotInYet.
  ///
  /// In de, this message translates to:
  /// **'WAR NOCH\nNICHT DRIN'**
  String get verdictNotInYet;

  /// No description provided for @verdictNoReentry.
  ///
  /// In de, this message translates to:
  /// **'NICHT\nWIEDER REIN'**
  String get verdictNoReentry;

  /// No description provided for @verdictNoExit.
  ///
  /// In de, this message translates to:
  /// **'KEIN\nRAUS-SCAN'**
  String get verdictNoExit;

  /// No description provided for @resultBack.
  ///
  /// In de, this message translates to:
  /// **'Wieder da'**
  String get resultBack;

  /// No description provided for @sayBye.
  ///
  /// In de, this message translates to:
  /// **'„Bis gleich!“'**
  String get sayBye;

  /// No description provided for @actionGoesOut.
  ///
  /// In de, this message translates to:
  /// **'Von drinnen, geht raus'**
  String get actionGoesOut;

  /// No description provided for @actionComeInAnyway.
  ///
  /// In de, this message translates to:
  /// **'Doch rein'**
  String get actionComeInAnyway;

  /// No description provided for @detailJustLeft.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Ticket ist eben jemand rausgegangen.'**
  String get detailJustLeft;

  /// No description provided for @sayJustLeft.
  ///
  /// In de, this message translates to:
  /// **'„Warst Du das gerade?“'**
  String get sayJustLeft;

  /// No description provided for @detailAlreadyOut.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Ticket ist schon jemand draußen.'**
  String get detailAlreadyOut;

  /// No description provided for @detailNotInYet.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Ticket war noch niemand drin.'**
  String get detailNotInYet;

  /// No description provided for @noteNoReentry.
  ///
  /// In de, this message translates to:
  /// **'Heute kommt niemand wieder rein.'**
  String get noteNoReentry;

  /// No description provided for @sayNoReentry.
  ///
  /// In de, this message translates to:
  /// **'„Heute geht es leider nicht wieder rein.“'**
  String get sayNoReentry;

  /// No description provided for @detailNoExitStamp.
  ///
  /// In de, this message translates to:
  /// **'Raus geht es hier mit Stempel, nicht mit Scan.'**
  String get detailNoExitStamp;

  /// No description provided for @noteStampOut.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Stempel auf die Hand.'**
  String get noteStampOut;

  /// No description provided for @detailNoExitNone.
  ///
  /// In de, this message translates to:
  /// **'Hier wird niemand rausgescannt.'**
  String get detailNoExitNone;

  /// No description provided for @detailNoExitTicket.
  ///
  /// In de, this message translates to:
  /// **'Dieses Ticket kannst Du nicht rausscannen.'**
  String get detailNoExitTicket;

  /// No description provided for @noteStampUntil.
  ///
  /// In de, this message translates to:
  /// **'Stempel von vor {time} Uhr gilt.'**
  String noteStampUntil(String time);

  /// No description provided for @detailScanAgain.
  ///
  /// In de, this message translates to:
  /// **'Dieser Scan zählt nicht.'**
  String get detailScanAgain;

  /// No description provided for @detailAppTooOld.
  ///
  /// In de, this message translates to:
  /// **'Diese App ist zu alt dafür. Hol Dir das Update.'**
  String get detailAppTooOld;

  /// No description provided for @scannerOfTotalLetIn.
  ///
  /// In de, this message translates to:
  /// **'von {total} eingelassen'**
  String scannerOfTotalLetIn(int total);

  /// No description provided for @scannerCountLabelLetIn.
  ///
  /// In de, this message translates to:
  /// **'{inside} von {total} eingelassen'**
  String scannerCountLabelLetIn(int inside, int total);

  /// No description provided for @countLetIn.
  ///
  /// In de, this message translates to:
  /// **'{count} eingelassen'**
  String countLetIn(int count);

  /// No description provided for @countInsideNow.
  ///
  /// In de, this message translates to:
  /// **'{count} gerade drin'**
  String countInsideNow(int count);

  /// No description provided for @noteNotForFire.
  ///
  /// In de, this message translates to:
  /// **'Keine Zählung für den Brandschutz.'**
  String get noteNotForFire;

  /// No description provided for @placeHeadline.
  ///
  /// In de, this message translates to:
  /// **'Vorn oder hinten?'**
  String get placeHeadline;

  /// No description provided for @placeLead.
  ///
  /// In de, this message translates to:
  /// **'Sag der App, wo Du stehst. Dann stimmt die Antwort.'**
  String get placeLead;

  /// No description provided for @placeDoor.
  ///
  /// In de, this message translates to:
  /// **'Einlass'**
  String get placeDoor;

  /// No description provided for @placeDoorHint.
  ///
  /// In de, this message translates to:
  /// **'Tickets und Pässe'**
  String get placeDoorHint;

  /// No description provided for @placeBackstage.
  ///
  /// In de, this message translates to:
  /// **'Backstage'**
  String get placeBackstage;

  /// No description provided for @placePit.
  ///
  /// In de, this message translates to:
  /// **'Fotograben'**
  String get placePit;

  /// No description provided for @placePassHint.
  ///
  /// In de, this message translates to:
  /// **'Nur Pässe'**
  String get placePassHint;

  /// No description provided for @placeChange.
  ///
  /// In de, this message translates to:
  /// **'Wechseln'**
  String get placeChange;

  /// No description provided for @placeNow.
  ///
  /// In de, this message translates to:
  /// **'Du stehst: {place}'**
  String placeNow(String place);

  /// No description provided for @scannerHintPass.
  ///
  /// In de, this message translates to:
  /// **'Halt den Pass vor die Kamera.'**
  String get scannerHintPass;

  /// No description provided for @stripNextPass.
  ///
  /// In de, this message translates to:
  /// **'Nächsten Pass hier ins Bild'**
  String get stripNextPass;

  /// No description provided for @passKindAct.
  ///
  /// In de, this message translates to:
  /// **'Act'**
  String get passKindAct;

  /// No description provided for @passKindCrew.
  ///
  /// In de, this message translates to:
  /// **'Crew'**
  String get passKindCrew;

  /// No description provided for @passKindPress.
  ///
  /// In de, this message translates to:
  /// **'Presse'**
  String get passKindPress;

  /// No description provided for @passCompanion.
  ///
  /// In de, this message translates to:
  /// **'Begleitung'**
  String get passCompanion;

  /// No description provided for @passCompanionOf.
  ///
  /// In de, this message translates to:
  /// **'Begleitung von {name}'**
  String passCompanionOf(String name);

  /// No description provided for @passGoodFor.
  ///
  /// In de, this message translates to:
  /// **'Gilt für {areas}'**
  String passGoodFor(String areas);

  /// No description provided for @passNotFor.
  ///
  /// In de, this message translates to:
  /// **'Gilt nicht für {areas}'**
  String passNotFor(String areas);

  /// No description provided for @verdictFrontOnly.
  ///
  /// In de, this message translates to:
  /// **'NUR\nVORN'**
  String get verdictFrontOnly;

  /// No description provided for @detailFrontOnlyBackstage.
  ///
  /// In de, this message translates to:
  /// **'Der Pass gilt nicht für Backstage.'**
  String get detailFrontOnlyBackstage;

  /// No description provided for @detailFrontOnlyPit.
  ///
  /// In de, this message translates to:
  /// **'Der Pass gilt nicht für den Fotograben.'**
  String get detailFrontOnlyPit;

  /// No description provided for @sayFrontOnly.
  ///
  /// In de, this message translates to:
  /// **'„Hier kommst Du damit nicht durch. Vorn schon.“'**
  String get sayFrontOnly;

  /// No description provided for @verdictNotYet.
  ///
  /// In de, this message translates to:
  /// **'NOCH\nNICHT'**
  String get verdictNotYet;

  /// No description provided for @detailNotYet.
  ///
  /// In de, this message translates to:
  /// **'Der Pass gilt ab {when}.'**
  String detailNotYet(String when);

  /// No description provided for @sayNotYet.
  ///
  /// In de, this message translates to:
  /// **'„Du bist zu früh. Ab {when} geht’s.“'**
  String sayNotYet(String when);

  /// No description provided for @verdictOver.
  ///
  /// In de, this message translates to:
  /// **'VORBEI'**
  String get verdictOver;

  /// No description provided for @detailPassOver.
  ///
  /// In de, this message translates to:
  /// **'Der Pass galt bis {when}.'**
  String detailPassOver(String when);

  /// No description provided for @sayPassOver.
  ///
  /// In de, this message translates to:
  /// **'„Der Pass ist abgelaufen. Wen suchst Du?“'**
  String get sayPassOver;

  /// No description provided for @detailPassEnded.
  ///
  /// In de, this message translates to:
  /// **'Dieser Pass gilt nicht mehr.'**
  String get detailPassEnded;

  /// No description provided for @sayPassEnded.
  ///
  /// In de, this message translates to:
  /// **'„Der gilt nicht mehr. Hast Du einen neuen Link?“'**
  String get sayPassEnded;

  /// No description provided for @notePassEnded.
  ///
  /// In de, this message translates to:
  /// **'Kein neuer Link? Such nach dem Namen.'**
  String get notePassEnded;

  /// No description provided for @detailPassOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'Der Pass gilt nicht für {event}.'**
  String detailPassOtherEvent(String event);

  /// No description provided for @sayPassOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'„Der Pass ist für ein anderes Event. Hast Du noch einen?“'**
  String get sayPassOtherEvent;

  /// No description provided for @verdictPassOnly.
  ///
  /// In de, this message translates to:
  /// **'NUR MIT\nPASS'**
  String get verdictPassOnly;

  /// No description provided for @detailPassOnly.
  ///
  /// In de, this message translates to:
  /// **'Das ist ein Ticket. Es bleibt gültig.'**
  String get detailPassOnly;

  /// No description provided for @sayPassOnly.
  ///
  /// In de, this message translates to:
  /// **'„Mit dem Ticket bitte vorn rein.“'**
  String get sayPassOnly;

  /// No description provided for @notePassFromList.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz geprüft, Stand {time} Uhr. Darum kein Name.'**
  String notePassFromList(String time);

  /// No description provided for @passWhen.
  ///
  /// In de, this message translates to:
  /// **'{day}, {time} Uhr'**
  String passWhen(String day, String time);

  /// No description provided for @listAnd.
  ///
  /// In de, this message translates to:
  /// **'{first} und {last}'**
  String listAnd(String first, String last);

  /// No description provided for @searchGuest.
  ///
  /// In de, this message translates to:
  /// **'Gast'**
  String get searchGuest;

  /// No description provided for @searchCompanion.
  ///
  /// In de, this message translates to:
  /// **'Begleitung'**
  String get searchCompanion;

  /// No description provided for @searchCompanionNumber.
  ///
  /// In de, this message translates to:
  /// **'Begleitung {number}'**
  String searchCompanionNumber(int number);

  /// No description provided for @searchPass.
  ///
  /// In de, this message translates to:
  /// **'Pass'**
  String get searchPass;

  /// No description provided for @searchConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} einlassen?'**
  String searchConfirmTitle(String name);

  /// No description provided for @searchConfirmBody.
  ///
  /// In de, this message translates to:
  /// **'Frag nach dem Namen.'**
  String get searchConfirmBody;

  /// No description provided for @searchUsed.
  ///
  /// In de, this message translates to:
  /// **'Für die Einladung gibt es schon ein Ticket. Such noch mal nach dem Namen.'**
  String get searchUsed;

  /// No description provided for @searchEnded.
  ///
  /// In de, this message translates to:
  /// **'Die Einladung gilt nicht mehr. Frag bei den Veranstaltern.'**
  String get searchEnded;

  /// No description provided for @searchPaused.
  ///
  /// In de, this message translates to:
  /// **'Gerade kein Einlass für Gäste. Frag bei den Veranstaltern.'**
  String get searchPaused;

  /// No description provided for @searchWasIn.
  ///
  /// In de, this message translates to:
  /// **'schon eingelassen'**
  String get searchWasIn;

  /// No description provided for @searchWasInAt.
  ///
  /// In de, this message translates to:
  /// **'eingelassen um {time} Uhr'**
  String searchWasInAt(String time);

  /// No description provided for @searchAtExit.
  ///
  /// In de, this message translates to:
  /// **'Die Suche lässt nur ein, auch wenn Du auf „Raus“ stehst.'**
  String get searchAtExit;

  /// No description provided for @searchPassesOnly.
  ///
  /// In de, this message translates to:
  /// **'Hier gelten nur Pässe.'**
  String get searchPassesOnly;

  /// No description provided for @searchNameLetInLabel.
  ///
  /// In de, this message translates to:
  /// **'{name} einlassen'**
  String searchNameLetInLabel(String name);

  /// No description provided for @scannerTypeCode.
  ///
  /// In de, this message translates to:
  /// **'Code tippen'**
  String get scannerTypeCode;

  /// No description provided for @searchOfflineCode.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz geht nur ein Code.'**
  String get searchOfflineCode;

  /// No description provided for @searchWhereBefore.
  ///
  /// In de, this message translates to:
  /// **'noch nicht drin'**
  String get searchWhereBefore;

  /// No description provided for @searchWhereIn.
  ///
  /// In de, this message translates to:
  /// **'drin'**
  String get searchWhereIn;

  /// No description provided for @searchWhereOut.
  ///
  /// In de, this message translates to:
  /// **'draußen'**
  String get searchWhereOut;

  /// No description provided for @searchLetOut.
  ///
  /// In de, this message translates to:
  /// **'Rauslassen'**
  String get searchLetOut;

  /// No description provided for @searchLetOutLabel.
  ///
  /// In de, this message translates to:
  /// **'{name}, Ticket {number} rauslassen'**
  String searchLetOutLabel(String name, int number);

  /// No description provided for @searchConfirmOutTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} rauslassen?'**
  String searchConfirmOutTitle(String name);

  /// No description provided for @noteTypedNotKept.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. Tipp den Code noch mal, sobald Netz da ist.'**
  String get noteTypedNotKept;

  /// No description provided for @noteTypedAgain.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeichert. Tipp den Code noch mal.'**
  String get noteTypedAgain;

  /// No description provided for @chipTie.
  ///
  /// In de, this message translates to:
  /// **'Chip zuordnen'**
  String get chipTie;

  /// No description provided for @chipTieLabel.
  ///
  /// In de, this message translates to:
  /// **'{name}: Chip zuordnen'**
  String chipTieLabel(String name);

  /// No description provided for @chipHold.
  ///
  /// In de, this message translates to:
  /// **'Halt den Chip ans Handy.'**
  String get chipHold;

  /// No description provided for @chipReplaces.
  ///
  /// In de, this message translates to:
  /// **'Der alte Chip gilt dann nicht mehr.'**
  String get chipReplaces;

  /// No description provided for @chipTying.
  ///
  /// In de, this message translates to:
  /// **'Wird zugeordnet.'**
  String get chipTying;

  /// No description provided for @chipTied.
  ///
  /// In de, this message translates to:
  /// **'Chip zugeordnet.'**
  String get chipTied;

  /// No description provided for @chipTiedHint.
  ///
  /// In de, this message translates to:
  /// **'Er gilt jetzt wie das Ticket. Handys ohne Netz kennen ihn noch nicht.'**
  String get chipTiedHint;

  /// No description provided for @chipUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get chipUndo;

  /// No description provided for @chipUndone.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig gemacht. Das Ticket hat jetzt keinen Chip.'**
  String get chipUndone;

  /// No description provided for @chipDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get chipDone;

  /// No description provided for @chipNotFit.
  ///
  /// In de, this message translates to:
  /// **'Dieser Chip passt nicht. Nimm einen anderen.'**
  String get chipNotFit;

  /// No description provided for @chipTaken.
  ///
  /// In de, this message translates to:
  /// **'Der Chip gehört schon zu einem anderen Ticket. Nimm einen anderen.'**
  String get chipTaken;

  /// No description provided for @chipTicketOut.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Ticket geht kein Chip mehr. Scann es noch mal.'**
  String get chipTicketOut;

  /// No description provided for @chipNotIn.
  ///
  /// In de, this message translates to:
  /// **'Erst einlassen, dann zuordnen. Scann das Ticket noch mal.'**
  String get chipNotIn;

  /// No description provided for @chipNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz kannst Du keinen Chip zuordnen. Scann einfach weiter.'**
  String get chipNoNetwork;

  /// No description provided for @chipNoAnswer.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht. Halt den Chip noch mal dran.'**
  String get chipNoAnswer;

  /// No description provided for @chipFailed.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt. Das Ticket gilt auch ohne Chip.'**
  String get chipFailed;

  /// No description provided for @chipRead.
  ///
  /// In de, this message translates to:
  /// **'Chip gelesen. Schau in die App.'**
  String get chipRead;

  /// No description provided for @chipScan.
  ///
  /// In de, this message translates to:
  /// **'Chip lesen'**
  String get chipScan;

  /// No description provided for @detailChipUnknown.
  ///
  /// In de, this message translates to:
  /// **'Der Chip gehört zu keinem Ticket.'**
  String get detailChipUnknown;

  /// No description provided for @detailChipNotInList.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht erst nach {time} Uhr zugeordnet.'**
  String detailChipNotInList(String time);

  /// No description provided for @sayShowTicket.
  ///
  /// In de, this message translates to:
  /// **'„Zeig mir bitte Dein Ticket.“'**
  String get sayShowTicket;

  /// No description provided for @noteScanTicket.
  ///
  /// In de, this message translates to:
  /// **'Scann das Ticket.'**
  String get noteScanTicket;

  /// No description provided for @noteOrByName.
  ///
  /// In de, this message translates to:
  /// **'Oder such den Namen.'**
  String get noteOrByName;

  /// No description provided for @noteChipNotInList.
  ///
  /// In de, this message translates to:
  /// **'Scann das Ticket. Mit Netz lädt die App eine neue Ticketliste.'**
  String get noteChipNotInList;

  /// No description provided for @chipEnd.
  ///
  /// In de, this message translates to:
  /// **'Chip entfernen'**
  String get chipEnd;

  /// No description provided for @chipEndLabel.
  ///
  /// In de, this message translates to:
  /// **'{name}, Ticket {number}: Chip entfernen'**
  String chipEndLabel(String name, int number);

  /// No description provided for @chipEndTitle.
  ///
  /// In de, this message translates to:
  /// **'Chip von {name} entfernen?'**
  String chipEndTitle(String name);

  /// No description provided for @chipEndBody.
  ///
  /// In de, this message translates to:
  /// **'Das Ticket gilt weiter, der Chip nicht mehr.'**
  String get chipEndBody;

  /// No description provided for @chipEnded.
  ///
  /// In de, this message translates to:
  /// **'Chip entfernt.'**
  String get chipEnded;

  /// No description provided for @moreChips.
  ///
  /// In de, this message translates to:
  /// **'Chips'**
  String get moreChips;

  /// No description provided for @moreChipsReady.
  ///
  /// In de, this message translates to:
  /// **'Dieses Handy liest Chips.'**
  String get moreChipsReady;

  /// No description provided for @moreChipsOff.
  ///
  /// In de, this message translates to:
  /// **'NFC ist aus. Schalt es in den Einstellungen des Handys ein, um Chips zu lesen.'**
  String get moreChipsOff;

  /// No description provided for @moreChipsNone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Handy kann keine Chips lesen.'**
  String get moreChipsNone;

  /// No description provided for @doublesTicketPlain.
  ///
  /// In de, this message translates to:
  /// **'Ein Ticket'**
  String get doublesTicketPlain;

  /// No description provided for @chipTakenAsk.
  ///
  /// In de, this message translates to:
  /// **'Der Chip gehört zu einem anderen Ticket. Dort entfernen und hier zuordnen?'**
  String get chipTakenAsk;

  /// No description provided for @chipMove.
  ///
  /// In de, this message translates to:
  /// **'Hier zuordnen'**
  String get chipMove;

  /// No description provided for @chipOther.
  ///
  /// In de, this message translates to:
  /// **'Anderen Chip nehmen'**
  String get chipOther;

  /// No description provided for @chipEndAsk.
  ///
  /// In de, this message translates to:
  /// **'Diesen Chip entfernen?'**
  String get chipEndAsk;

  /// No description provided for @chipEndedHint.
  ///
  /// In de, this message translates to:
  /// **'Handys ohne Netz nehmen ihn noch an, bis sie wieder Netz haben.'**
  String get chipEndedHint;

  /// No description provided for @reasonChipEnded.
  ///
  /// In de, this message translates to:
  /// **'Chip galt nicht mehr'**
  String get reasonChipEnded;

  /// No description provided for @chipNotShown.
  ///
  /// In de, this message translates to:
  /// **'Scann das Ticket und tipp auf „Chip zuordnen“.'**
  String get chipNotShown;

  /// No description provided for @resultSameAgain.
  ///
  /// In de, this message translates to:
  /// **'Dasselbe Ticket noch einmal'**
  String get resultSameAgain;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
