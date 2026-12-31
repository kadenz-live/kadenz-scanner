// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Kadenz Scanner';

  @override
  String get settingsLicenses => 'Open-Source-Lizenzen';

  @override
  String get loginEmail => 'E-Mail';

  @override
  String get loginPassword => 'Passwort';

  @override
  String get loginButton => 'Anmelden';

  @override
  String get scannerManualEntryTitle => 'Code manuell eingeben';

  @override
  String get scannerManualEntryHelp =>
      'Aufgedruckten Code (TIX-XXXXXXXX) eingeben und auf Prüfen tippen.';

  @override
  String get scannerManualEntryHint => 'TIX-XXXXXXXX';

  @override
  String get scannerManualEntryCancel => 'Abbrechen';

  @override
  String get scannerManualEntryValidate => 'Prüfen';

  @override
  String get manifestRejectionSignatureInvalid =>
      'Die Liste wurde unterwegs verändert.';

  @override
  String get manifestRejectionSignatureMissing =>
      'Der Liste fehlt die Unterschrift von Kadenz.';

  @override
  String get manifestRejectionSignatureUnknownKey =>
      'Diese App kennt die Unterschrift nicht. Lade die neue Version.';

  @override
  String get manifestRejectionMalformed => 'Die Liste ist nicht lesbar.';

  @override
  String get manifestRejectionWrongEvent =>
      'Die Liste gehört zu einem anderen Event.';

  @override
  String get offlineManifestUnverified =>
      'Ob die Liste von Kadenz ist, kann diese App noch nicht prüfen.';

  @override
  String get buildRefused =>
      'Diese Version der App ist nicht sicher und startet nicht. Lade die neue Version.';

  @override
  String get splashLabel => 'Kadenz Einlasskontrolle';

  @override
  String get back => 'Zurück';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get gotIt => 'Alles klar';

  @override
  String get loading => 'Lädt';

  @override
  String get signOut => 'Abmelden';

  @override
  String get loginHeadline => 'Wer macht\ndie Tür?';

  @override
  String get loginLead => 'Melde Dich mit Deinem Account bei Kadenz an.';

  @override
  String get loginShow => 'Zeigen';

  @override
  String get loginHide => 'Verbergen';

  @override
  String get loginForgot => 'Passwort vergessen';

  @override
  String get loginForgotBody =>
      'Setz es bei Kadenz im Web zurück, auf kadenz.live. Danach meldest Du Dich hier an.';

  @override
  String get loginWrong => 'E-Mail oder Passwort stimmt nicht.';

  @override
  String get loginNoNetwork => 'Kein Netz. Zum Anmelden brauchst Du Netz.';

  @override
  String get loginFailed =>
      'Das Anmelden hat nicht geklappt. Versuch es noch mal.';

  @override
  String get loginTooMany => 'Zu viele Versuche. Warte kurz.';

  @override
  String get loginLocked =>
      'Dein Account ist gerade gesperrt. Schau in Deine Mails.';

  @override
  String get codeHeadline => 'Noch sechs Ziffern.';

  @override
  String get codeLead =>
      'Sie stehen in Deiner Authenticator-App. Nach der letzten geht es von allein weiter.';

  @override
  String get codeFieldLabel => 'Code mit sechs Ziffern';

  @override
  String get codeOtherWay => 'Anders bestätigen';

  @override
  String get codeWrong => 'Der Code stimmt nicht. Nimm den neuen aus der App.';

  @override
  String get codeExpired =>
      'Das hat zu lange gedauert. Gib Dein Passwort noch mal ein.';

  @override
  String get codeUnreadable =>
      'Deine Authenticator-App passt nicht mehr. Richte sie im Web neu ein.';

  @override
  String get recoveryHeadline => 'Dein Wiederherstellungscode.';

  @override
  String get recoveryLead => 'Jeder geht nur einmal.';

  @override
  String get recoveryLabel => 'Wiederherstellungscode';

  @override
  String get recoveryConfirm => 'Bestätigen';

  @override
  String get recoveryUseApp => 'Code aus der App nehmen';

  @override
  String get passkeyHeadline => 'Passkeys gehen hier noch nicht.';

  @override
  String get passkeyBody =>
      'Melde Dich auf einem anderen Weg an: Richte bei Kadenz im Web eine Authenticator-App ein, dann klappt es hier.';

  @override
  String get reloginHeadline => 'Kurz neu\nanmelden.';

  @override
  String get reloginLead => 'Deine 24 Stunden sind um.';

  @override
  String reloginWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Einlässe sind noch auf diesem Handy und gehen danach raus.',
      one: '1 Einlass ist noch auf diesem Handy und geht danach raus.',
    );
    return '$_temp0';
  }

  @override
  String get reloginButton => 'Anmelden und weiter scannen';

  @override
  String get sessionHeadline => 'Melde Dich\nnoch mal an.';

  @override
  String sessionBody(String time) {
    return 'Sonst bist Du um $time Uhr abgemeldet, mitten im Einlass. Eine Anmeldung hält 24 Stunden.';
  }

  @override
  String get sessionNow => 'Neu anmelden';

  @override
  String get sessionLater => 'Später';

  @override
  String get eventsHeadline => 'Wo stehst Du\nheute?';

  @override
  String eventsToday(String date) {
    return 'Heute, $date';
  }

  @override
  String get eventsEarlier => 'Früher begonnen';

  @override
  String get eventsLater => 'Später';

  @override
  String eventVenueTime(String venue, String time) {
    return '$venue, $time Uhr';
  }

  @override
  String eventTime(String time) {
    return '$time Uhr';
  }

  @override
  String eventTickets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tickets',
      one: '1 Ticket',
    );
    return '$_temp0';
  }

  @override
  String get dateLong => 'EEEE, d. MMMM';

  @override
  String get dateShort => 'EEE, d. MMMM';

  @override
  String get eventsNoneHeadline => 'Noch keine\nTür für Dich.';

  @override
  String get eventsNoneBody =>
      'Du bist bei keinem Event für den Einlass eingetragen. Das machen die Veranstalter.';

  @override
  String get eventsNoneTell => 'Gib ihnen diese Adresse:';

  @override
  String get eventsReload => 'Noch mal nachsehen';

  @override
  String get eventsStored => 'Kein Netz. Das ist der Stand von vorhin.';

  @override
  String get eventsNoNetwork => 'Kein Netz.';

  @override
  String get eventsNoAnswer => 'Kadenz antwortet gerade nicht.';

  @override
  String scannerOfTotal(int total) {
    return 'von $total drin';
  }

  @override
  String scannerCountLabel(int inside, int total) {
    return '$inside von $total drin';
  }

  @override
  String get scannerTorch => 'Licht';

  @override
  String get scannerNameOrCode => 'Name oder Code';

  @override
  String get scannerNameNeedsNetwork => 'Name nur mit Netz';

  @override
  String get scannerMore => 'Mehr';

  @override
  String get scannerHint => 'Halt das Ticket vor die Kamera.';

  @override
  String get scannerChecking => 'Wird geprüft';

  @override
  String get offlineTitle => 'Kein Netz. Scann einfach weiter.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einlässe warten hier und gehen später von allein raus.',
      one: '1 Einlass wartet hier und geht später von allein raus.',
      zero: 'Was Du einlässt, geht später von allein raus.',
    );
    return '$_temp0';
  }

  @override
  String get offlineNoList =>
      'Kein Netz. Auf diesem Handy ist noch keine Liste.';

  @override
  String get backTitle => 'Netz ist wieder da.';

  @override
  String backSending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einlässe werden gesendet. Du kannst weiter scannen.',
      one: '1 Einlass wird gesendet. Du kannst weiter scannen.',
    );
    return '$_temp0';
  }

  @override
  String get cameraDenied => 'Die App darf die Kamera nicht benutzen.';

  @override
  String get cameraDeniedHint =>
      'Erlaub die Kamera in den Einstellungen des Handys.';

  @override
  String get cameraUnsupported => 'Keine Kamera verfügbar';

  @override
  String get cameraError => 'Kamerafehler';

  @override
  String get cameraFaultHint => 'Nimm „Name oder Code“.';

  @override
  String get cameraRetry => 'Erneut versuchen';

  @override
  String get verdictYes => 'JA';

  @override
  String get verdictAlreadyIn => 'SCHON\nDRIN';

  @override
  String get verdictOtherEvent => 'ANDERES\nEVENT';

  @override
  String get verdictOtherDay => 'ANDERER\nTAG';

  @override
  String get verdictNotValid => 'NICHT\nGÜLTIG';

  @override
  String get verdictNoTicket => 'KEIN\nTICKET';

  @override
  String get verdictNotChecked => 'NICHT\nGEPRÜFT';

  @override
  String get verdictNotInList => 'NICHT IN\nDER LISTE';

  @override
  String get resultOnePerson => '1 Person';

  @override
  String resultTicketNumber(int number) {
    return 'Ticket $number';
  }

  @override
  String resultHolderTicket(String name, int number) {
    return '$name, Ticket $number';
  }

  @override
  String resultGuestOf(String name) {
    return 'Gast von $name';
  }

  @override
  String resultSince(String time) {
    return 'Seit $time Uhr';
  }

  @override
  String detailOtherEvent(String event) {
    return 'Das Ticket gilt nicht für $event.';
  }

  @override
  String detailOtherDayFrom(String event, String date) {
    return '$event ist ab $date.';
  }

  @override
  String detailOtherDay(String event) {
    return '$event ist nicht heute.';
  }

  @override
  String get detailWithdrawn => 'Zurückgegeben oder beendet.';

  @override
  String get detailCancelled => 'Das Event ist abgesagt.';

  @override
  String get detailHeld => 'Für dieses Event gibt es gerade keinen Einlass.';

  @override
  String get detailOver => 'Der Einlass ist vorbei.';

  @override
  String get detailOutdatedCode => 'Das ist ein alter Code.';

  @override
  String get detailListInvalid => 'In der Liste steht: nicht gültig.';

  @override
  String get detailNoTicket => 'Der Code ist nicht von Kadenz.';

  @override
  String get detailTypedUnknown => 'Diesen Code gibt es hier nicht.';

  @override
  String get detailServerSilent => 'Kadenz antwortet gerade nicht.';

  @override
  String get detailNoList =>
      'Kein Netz, und auf diesem Handy ist noch keine Liste.';

  @override
  String get detailListTooOld => 'Kein Netz, und die Liste ist zu alt.';

  @override
  String get detailNotAllowed =>
      'Du bist für dieses Event nicht für den Einlass eingetragen.';

  @override
  String get detailUnknownAnswer => 'Diese App kann die Antwort nicht lesen.';

  @override
  String get detailEventGone => 'Dieses Event ist nicht mehr da. Wähl es neu.';

  @override
  String get detailCodeNeedsNetwork => 'Codes von Hand brauchen Netz.';

  @override
  String detailNotInList(String time) {
    return 'Vielleicht erst nach $time Uhr gebucht.';
  }

  @override
  String get sayAlreadyIn =>
      '„Mit dem Ticket ist schon jemand drin. Habt Ihr noch ein zweites?“';

  @override
  String get sayOtherEvent =>
      '„Das ist für ein anderes Event. Schau mal, ob Du noch eins hast.“';

  @override
  String sayOtherDayFrom(String weekday) {
    return '„Dein Ticket ist erst für $weekday. Heute kommst Du damit nicht rein.“';
  }

  @override
  String get sayOtherDay =>
      '„Dein Ticket ist für einen anderen Tag. Heute kommst Du damit nicht rein.“';

  @override
  String get sayNotValid =>
      '„Dein Ticket gilt nicht mehr. Schau bitte in Deine Mails, da steht mehr dazu.“';

  @override
  String get sayNoTicket =>
      '„Das ist ein anderer Code. Hast Du die Mail mit dem Ticket?“';

  @override
  String get sayNotChecked => '„Moment, lass das Handy bitte noch kurz da.“';

  @override
  String get sayNotInList => '„Stell Dich kurz an die Seite, ich frag nach.“';

  @override
  String get noteRetrying => 'Die App versucht es von allein weiter.';

  @override
  String get noteStamp => 'Stempel auf der Hand? Dann rein.';

  @override
  String get noteNotYet => 'Noch nicht einlassen.';

  @override
  String get noteScanAgain => 'Scan noch mal.';

  @override
  String get noteScanWithNetwork => 'Mit Netz noch mal scannen.';

  @override
  String noteCheckedWithList(String time) {
    return 'Mit der Liste von $time Uhr geprüft. Darin stehen keine Namen.';
  }

  @override
  String get stripNext => 'Nächstes Ticket hier ins Bild';

  @override
  String get stripKeep => 'Handy hier im Bild lassen';

  @override
  String countInside(int count) {
    return '$count drin';
  }

  @override
  String get searchBack => 'Zurück zum Scannen';

  @override
  String get searchHint => 'Drei Buchstaben reichen.';

  @override
  String get searchClear => 'Eingabe löschen';

  @override
  String get searchCheckCode => 'Code prüfen';

  @override
  String get searchLetIn => 'Einlassen';

  @override
  String searchLetInLabel(String name, int number) {
    return '$name, Ticket $number einlassen';
  }

  @override
  String searchInSince(String time) {
    return 'drin seit $time Uhr';
  }

  @override
  String get searchIn => 'schon drin';

  @override
  String get searchNobody => 'Niemand mit diesem Namen.';

  @override
  String get searchAsk => '„Wer von Euch hat gebucht?“';

  @override
  String get searchNobodyBody =>
      'Alle Tickets einer Buchung laufen auf einen Namen. Der Code vom Ticket geht auch.';

  @override
  String get searchMore => 'Es gibt mehr Treffer. Tipp mehr vom Namen.';

  @override
  String get searchNoNetwork => 'Kein Netz. Die Suche braucht Netz.';

  @override
  String get searchNoAnswer => 'Kadenz antwortet gerade nicht. Tipp noch mal.';

  @override
  String get searchOtherDay => 'Heute ist dafür kein Einlass.';

  @override
  String get searchGone => 'Dieses Ticket gibt es nicht mehr.';

  @override
  String get searchFailed => 'Das hat nicht geklappt.';

  @override
  String doublesPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passen.',
      one: '1 passt.',
    );
    return '$_temp0';
  }

  @override
  String doublesDouble(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waren doppelt.',
      one: '1 war doppelt.',
    );
    return '$_temp0';
  }

  @override
  String doublesRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passen nicht.',
      one: '1 passt nicht.',
    );
    return '$_temp0';
  }

  @override
  String get doublesBody =>
      'Ohne Netz konnten zwei Handys nichts voneinander wissen. Die Leute sind drin, Du musst nichts tun.';

  @override
  String get doublesRefusedBody =>
      'Manche Einlässe hat Kadenz nicht angenommen. Sag dem Veranstalter Bescheid.';

  @override
  String doublesTicket(String suffix) {
    return 'Ticket …$suffix';
  }

  @override
  String doublesOtherPhone(String time) {
    return '$time Uhr an einem anderen Handy';
  }

  @override
  String doublesHere(String time) {
    return '$time Uhr hier';
  }

  @override
  String get reasonNotEligible => 'Ticket nicht gültig';

  @override
  String get reasonDoorClosed => 'Anderer Tag';

  @override
  String get reasonUnknown => 'Unbekanntes Ticket';

  @override
  String get reasonOther => 'Nicht angenommen';

  @override
  String get keepScanning => 'Weiter scannen';

  @override
  String get moreRecent => 'Zuletzt';

  @override
  String get moreRecentEmpty => 'Noch nichts.';

  @override
  String get moreSounds => 'So klingt es';

  @override
  String get moreSoundNo => 'Nein';

  @override
  String get moreDoor => 'Einlass';

  @override
  String get moreOtherEvent => 'Anderes Event';

  @override
  String moreNow(String value) {
    return 'Jetzt: $value';
  }

  @override
  String get moreOtherCamera => 'Andere Kamera';

  @override
  String get moreCameraBack => 'hinten';

  @override
  String get moreCameraFront => 'vorne';

  @override
  String get moreReady => 'Bereit ohne Netz';

  @override
  String moreReadyDetail(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tickets',
      one: '1 Ticket',
    );
    return '$_temp0 auf diesem Handy, Stand $time Uhr';
  }

  @override
  String get moreNotReady => 'Noch nicht bereit ohne Netz';

  @override
  String get moreNotReadyDetail =>
      'Die Liste ist nicht geladen. Tipp zum Laden.';

  @override
  String moreListRejected(String reason) {
    return 'Neue Liste abgelehnt: $reason';
  }

  @override
  String moreWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einlässe warten noch auf dem Handy.',
      one: '1 Einlass wartet noch auf dem Handy.',
    );
    return '$_temp0';
  }

  @override
  String get signOutWaitingBody =>
      'Auf diesem Handy warten noch Einlässe. Sie gehen erst raus, wenn Du Dich wieder mit diesem Account anmeldest.';
}
