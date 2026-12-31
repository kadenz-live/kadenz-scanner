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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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
  /// **'Die Liste wurde unterwegs verändert.'**
  String get manifestRejectionSignatureInvalid;

  /// No description provided for @manifestRejectionSignatureMissing.
  ///
  /// In de, this message translates to:
  /// **'Der Liste fehlt die Unterschrift von Kadenz.'**
  String get manifestRejectionSignatureMissing;

  /// No description provided for @manifestRejectionSignatureUnknownKey.
  ///
  /// In de, this message translates to:
  /// **'Diese App kennt die Unterschrift nicht. Lade die neue Version.'**
  String get manifestRejectionSignatureUnknownKey;

  /// No description provided for @manifestRejectionMalformed.
  ///
  /// In de, this message translates to:
  /// **'Die Liste ist nicht lesbar.'**
  String get manifestRejectionMalformed;

  /// No description provided for @manifestRejectionWrongEvent.
  ///
  /// In de, this message translates to:
  /// **'Die Liste gehört zu einem anderen Event.'**
  String get manifestRejectionWrongEvent;

  /// No description provided for @offlineManifestUnverified.
  ///
  /// In de, this message translates to:
  /// **'Ob die Liste von Kadenz ist, kann diese App noch nicht prüfen.'**
  String get offlineManifestUnverified;

  /// No description provided for @buildRefused.
  ///
  /// In de, this message translates to:
  /// **'Diese Version der App ist nicht sicher und startet nicht. Lade die neue Version.'**
  String get buildRefused;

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
  /// **'Setz es bei Kadenz im Web zurück, auf kadenz.live. Danach meldest Du Dich hier an.'**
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
  /// **'Anders bestätigen'**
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
  /// **'Deine Authenticator-App passt nicht mehr. Richte sie im Web neu ein.'**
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
  /// **'Melde Dich auf einem anderen Weg an: Richte bei Kadenz im Web eine Authenticator-App ein, dann klappt es hier.'**
  String get passkeyBody;

  /// No description provided for @reloginHeadline.
  ///
  /// In de, this message translates to:
  /// **'Kurz neu\nanmelden.'**
  String get reloginHeadline;

  /// No description provided for @reloginLead.
  ///
  /// In de, this message translates to:
  /// **'Deine 24 Stunden sind um.'**
  String get reloginLead;

  /// No description provided for @reloginWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Einlass ist noch auf diesem Handy und geht danach raus.} other{{count} Einlässe sind noch auf diesem Handy und gehen danach raus.}}'**
  String reloginWaiting(int count);

  /// No description provided for @reloginButton.
  ///
  /// In de, this message translates to:
  /// **'Anmelden und weiter scannen'**
  String get reloginButton;

  /// No description provided for @sessionHeadline.
  ///
  /// In de, this message translates to:
  /// **'Melde Dich\nnoch mal an.'**
  String get sessionHeadline;

  /// No description provided for @sessionBody.
  ///
  /// In de, this message translates to:
  /// **'Sonst bist Du um {time} Uhr abgemeldet, mitten im Einlass. Eine Anmeldung hält 24 Stunden.'**
  String sessionBody(String time);

  /// No description provided for @sessionNow.
  ///
  /// In de, this message translates to:
  /// **'Neu anmelden'**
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
  /// **'Gib ihnen diese Adresse:'**
  String get eventsNoneTell;

  /// No description provided for @eventsReload.
  ///
  /// In de, this message translates to:
  /// **'Noch mal nachsehen'**
  String get eventsReload;

  /// No description provided for @eventsStored.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Das ist der Stand von vorhin.'**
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
  /// **'Name nur mit Netz'**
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
  /// **'{count, plural, =0{Was Du einlässt, geht später von allein raus.} =1{1 Einlass wartet hier und geht später von allein raus.} other{{count} Einlässe warten hier und gehen später von allein raus.}}'**
  String offlineWaiting(int count);

  /// No description provided for @offlineNoList.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Auf diesem Handy ist noch keine Liste.'**
  String get offlineNoList;

  /// No description provided for @backTitle.
  ///
  /// In de, this message translates to:
  /// **'Netz ist wieder da.'**
  String get backTitle;

  /// No description provided for @backSending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Einlass wird gesendet. Du kannst weiter scannen.} other{{count} Einlässe werden gesendet. Du kannst weiter scannen.}}'**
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
  /// **'Keine Kamera verfügbar'**
  String get cameraUnsupported;

  /// No description provided for @cameraError.
  ///
  /// In de, this message translates to:
  /// **'Kamerafehler'**
  String get cameraError;

  /// No description provided for @cameraFaultHint.
  ///
  /// In de, this message translates to:
  /// **'Nimm „Name oder Code“.'**
  String get cameraFaultHint;

  /// No description provided for @cameraRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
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
  /// **'ANDERES\nEVENT'**
  String get verdictOtherEvent;

  /// No description provided for @verdictOtherDay.
  ///
  /// In de, this message translates to:
  /// **'ANDERER\nTAG'**
  String get verdictOtherDay;

  /// No description provided for @verdictNotValid.
  ///
  /// In de, this message translates to:
  /// **'NICHT\nGÜLTIG'**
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
  /// **'NICHT IN\nDER LISTE'**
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
  /// **'{event} ist ab {date}.'**
  String detailOtherDayFrom(String event, String date);

  /// No description provided for @detailOtherDay.
  ///
  /// In de, this message translates to:
  /// **'{event} ist nicht heute.'**
  String detailOtherDay(String event);

  /// No description provided for @detailWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'Zurückgegeben oder beendet.'**
  String get detailWithdrawn;

  /// No description provided for @detailCancelled.
  ///
  /// In de, this message translates to:
  /// **'Das Event ist abgesagt.'**
  String get detailCancelled;

  /// No description provided for @detailHeld.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Event gibt es gerade keinen Einlass.'**
  String get detailHeld;

  /// No description provided for @detailOver.
  ///
  /// In de, this message translates to:
  /// **'Der Einlass ist vorbei.'**
  String get detailOver;

  /// No description provided for @detailOutdatedCode.
  ///
  /// In de, this message translates to:
  /// **'Das ist ein alter Code.'**
  String get detailOutdatedCode;

  /// No description provided for @detailListInvalid.
  ///
  /// In de, this message translates to:
  /// **'In der Liste steht: nicht gültig.'**
  String get detailListInvalid;

  /// No description provided for @detailNoTicket.
  ///
  /// In de, this message translates to:
  /// **'Der Code ist nicht von Kadenz.'**
  String get detailNoTicket;

  /// No description provided for @detailTypedUnknown.
  ///
  /// In de, this message translates to:
  /// **'Diesen Code gibt es hier nicht.'**
  String get detailTypedUnknown;

  /// No description provided for @detailServerSilent.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht.'**
  String get detailServerSilent;

  /// No description provided for @detailNoList.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz, und auf diesem Handy ist noch keine Liste.'**
  String get detailNoList;

  /// No description provided for @detailListTooOld.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz, und die Liste ist zu alt.'**
  String get detailListTooOld;

  /// No description provided for @detailNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Du bist für dieses Event nicht für den Einlass eingetragen.'**
  String get detailNotAllowed;

  /// No description provided for @detailUnknownAnswer.
  ///
  /// In de, this message translates to:
  /// **'Diese App kann die Antwort nicht lesen.'**
  String get detailUnknownAnswer;

  /// No description provided for @detailEventGone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Event ist nicht mehr da. Wähl es neu.'**
  String get detailEventGone;

  /// No description provided for @detailCodeNeedsNetwork.
  ///
  /// In de, this message translates to:
  /// **'Codes von Hand brauchen Netz.'**
  String get detailCodeNeedsNetwork;

  /// No description provided for @detailNotInList.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht erst nach {time} Uhr gebucht.'**
  String detailNotInList(String time);

  /// No description provided for @sayAlreadyIn.
  ///
  /// In de, this message translates to:
  /// **'„Mit dem Ticket ist schon jemand drin. Habt Ihr noch ein zweites?“'**
  String get sayAlreadyIn;

  /// No description provided for @sayOtherEvent.
  ///
  /// In de, this message translates to:
  /// **'„Das ist für ein anderes Event. Schau mal, ob Du noch eins hast.“'**
  String get sayOtherEvent;

  /// No description provided for @sayOtherDayFrom.
  ///
  /// In de, this message translates to:
  /// **'„Dein Ticket ist erst für {weekday}. Heute kommst Du damit nicht rein.“'**
  String sayOtherDayFrom(String weekday);

  /// No description provided for @sayOtherDay.
  ///
  /// In de, this message translates to:
  /// **'„Dein Ticket ist für einen anderen Tag. Heute kommst Du damit nicht rein.“'**
  String get sayOtherDay;

  /// No description provided for @sayNotValid.
  ///
  /// In de, this message translates to:
  /// **'„Dein Ticket gilt nicht mehr. Schau bitte in Deine Mails, da steht mehr dazu.“'**
  String get sayNotValid;

  /// No description provided for @sayNoTicket.
  ///
  /// In de, this message translates to:
  /// **'„Das ist ein anderer Code. Hast Du die Mail mit dem Ticket?“'**
  String get sayNoTicket;

  /// No description provided for @sayNotChecked.
  ///
  /// In de, this message translates to:
  /// **'„Moment, lass das Handy bitte noch kurz da.“'**
  String get sayNotChecked;

  /// No description provided for @sayNotInList.
  ///
  /// In de, this message translates to:
  /// **'„Stell Dich kurz an die Seite, ich frag nach.“'**
  String get sayNotInList;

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
  /// **'Noch nicht einlassen.'**
  String get noteNotYet;

  /// No description provided for @noteScanAgain.
  ///
  /// In de, this message translates to:
  /// **'Scan noch mal.'**
  String get noteScanAgain;

  /// No description provided for @noteScanWithNetwork.
  ///
  /// In de, this message translates to:
  /// **'Mit Netz noch mal scannen.'**
  String get noteScanWithNetwork;

  /// No description provided for @noteCheckedWithList.
  ///
  /// In de, this message translates to:
  /// **'Mit der Liste von {time} Uhr geprüft. Darin stehen keine Namen.'**
  String noteCheckedWithList(String time);

  /// No description provided for @stripNext.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Ticket hier ins Bild'**
  String get stripNext;

  /// No description provided for @stripKeep.
  ///
  /// In de, this message translates to:
  /// **'Handy hier im Bild lassen'**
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
  /// **'Es gibt mehr Treffer. Tipp mehr vom Namen.'**
  String get searchMore;

  /// No description provided for @searchNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Kein Netz. Die Suche braucht Netz.'**
  String get searchNoNetwork;

  /// No description provided for @searchNoAnswer.
  ///
  /// In de, this message translates to:
  /// **'Kadenz antwortet gerade nicht. Tipp noch mal.'**
  String get searchNoAnswer;

  /// No description provided for @searchOtherDay.
  ///
  /// In de, this message translates to:
  /// **'Heute ist dafür kein Einlass.'**
  String get searchOtherDay;

  /// No description provided for @searchGone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Ticket gibt es nicht mehr.'**
  String get searchGone;

  /// No description provided for @searchFailed.
  ///
  /// In de, this message translates to:
  /// **'Das hat nicht geklappt.'**
  String get searchFailed;

  /// No description provided for @doublesPassed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 passt.} other{{count} passen.}}'**
  String doublesPassed(int count);

  /// No description provided for @doublesDouble.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 war doppelt.} other{{count} waren doppelt.}}'**
  String doublesDouble(int count);

  /// No description provided for @doublesRefused.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 passt nicht.} other{{count} passen nicht.}}'**
  String doublesRefused(int count);

  /// No description provided for @doublesBody.
  ///
  /// In de, this message translates to:
  /// **'Ohne Netz konnten zwei Handys nichts voneinander wissen. Die Leute sind drin, Du musst nichts tun.'**
  String get doublesBody;

  /// No description provided for @doublesRefusedBody.
  ///
  /// In de, this message translates to:
  /// **'Manche Einlässe hat Kadenz nicht angenommen. Sag dem Veranstalter Bescheid.'**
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
  /// **'Ticket nicht gültig'**
  String get reasonNotEligible;

  /// No description provided for @reasonDoorClosed.
  ///
  /// In de, this message translates to:
  /// **'Anderer Tag'**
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
  /// **'Weiter scannen'**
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
  /// **'Nein'**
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
  /// **'Bereit ohne Netz'**
  String get moreReady;

  /// No description provided for @moreReadyDetail.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Ticket} other{{count} Tickets}} auf diesem Handy, Stand {time} Uhr'**
  String moreReadyDetail(int count, String time);

  /// No description provided for @moreNotReady.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht bereit ohne Netz'**
  String get moreNotReady;

  /// No description provided for @moreNotReadyDetail.
  ///
  /// In de, this message translates to:
  /// **'Die Liste ist nicht geladen. Tipp zum Laden.'**
  String get moreNotReadyDetail;

  /// No description provided for @moreListRejected.
  ///
  /// In de, this message translates to:
  /// **'Neue Liste abgelehnt: {reason}'**
  String moreListRejected(String reason);

  /// No description provided for @moreWaiting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Einlass wartet noch auf dem Handy.} other{{count} Einlässe warten noch auf dem Handy.}}'**
  String moreWaiting(int count);

  /// No description provided for @signOutWaitingBody.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Handy warten noch Einlässe. Sie gehen erst raus, wenn Du Dich wieder mit diesem Account anmeldest.'**
  String get signOutWaitingBody;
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
