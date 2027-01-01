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
      'Sie wurde unterwegs verändert. Lade sie noch mal.';

  @override
  String get manifestRejectionSignatureMissing =>
      'Ihr fehlt die Unterschrift von Kadenz. Lade sie noch mal.';

  @override
  String get manifestRejectionSignatureUnknownKey =>
      'Diese App ist zu alt dafür. Hol Dir das Update.';

  @override
  String get manifestRejectionMalformed =>
      'Sie ist nicht lesbar. Lade sie noch mal.';

  @override
  String get manifestRejectionWrongEvent =>
      'Sie gehört zu einem anderen Event. Lade sie noch mal.';

  @override
  String get offlineManifestUnverified =>
      'Ob die Ticketliste echt ist, prüft diese App noch nicht. Du kannst trotzdem scannen.';

  @override
  String get buildRefused =>
      'Diese Version der App ist nicht sicher und startet nicht. Hol Dir das Update.';

  @override
  String get fieldMissing => 'Hier fehlt noch was.';

  @override
  String get stripHeld => 'Antwort bleibt. Tipp zum Schließen.';

  @override
  String searchAdmitted(String time) {
    return 'JA, drin seit $time Uhr';
  }

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
    );
    return '$_temp0';
  }

  @override
  String get moreReloadHint => 'Tippen lädt neu.';

  @override
  String get moreListLoaded => 'Ticketliste geladen.';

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
      'Setz es auf kadenz.live zurück. Danach meldest Du Dich hier an.';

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
  String get codeOtherWay => 'Wiederherstellungscode nehmen';

  @override
  String get codeWrong => 'Der Code stimmt nicht. Nimm den neuen aus der App.';

  @override
  String get codeExpired =>
      'Das hat zu lange gedauert. Gib Dein Passwort noch mal ein.';

  @override
  String get codeUnreadable =>
      'Deine Authenticator-App passt nicht mehr. Richte sie auf kadenz.live neu ein.';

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
      'Richte auf kadenz.live eine Authenticator-App ein. Dann kannst Du Dich hier anmelden.';

  @override
  String get reloginHeadline => 'Melde Dich\nnoch mal an.';

  @override
  String get reloginLead =>
      'Du bist abgemeldet. Eine Anmeldung hält 24 Stunden.';

  @override
  String reloginWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Leute sind noch nicht nachgetragen. Das macht die App nach dem Anmelden.',
      one:
          '1 Person ist noch nicht nachgetragen. Das macht die App nach dem Anmelden.',
    );
    return '$_temp0';
  }

  @override
  String get reloginButton => 'Anmelden und weiterscannen';

  @override
  String get sessionHeadline => 'Melde Dich\nnoch mal an.';

  @override
  String sessionBody(String time) {
    return 'Um $time Uhr bist Du sonst abgemeldet, mitten im Einlass. Eine Anmeldung hält 24 Stunden.';
  }

  @override
  String get sessionNow => 'Noch mal anmelden';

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
  String get eventsNoneTell => 'Gib ihnen diese E-Mail-Adresse:';

  @override
  String get eventsReload => 'Noch mal nachsehen';

  @override
  String get eventsStored => 'Kein Netz. Das sind die Events vom letzten Mal.';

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
  String get scannerNameNeedsNetwork => 'Suche nur mit Netz';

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
      other: 'Die App trägt $count Leute später nach.',
      one: 'Die App trägt 1 Person später nach.',
      zero: 'Die App merkt sich, wen Du einlässt.',
    );
    return '$_temp0';
  }

  @override
  String get offlineNoList =>
      'Kein Netz, keine Ticketliste. Such Dir kurz Netz.';

  @override
  String get backTitle => 'Netz ist wieder da.';

  @override
  String backSending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scann weiter. Die App trägt $count Leute nach.',
      one: 'Scann weiter. Die App trägt 1 Person nach.',
    );
    return '$_temp0';
  }

  @override
  String get cameraDenied => 'Die App darf die Kamera nicht benutzen.';

  @override
  String get cameraDeniedHint =>
      'Erlaub die Kamera in den Einstellungen des Handys.';

  @override
  String get cameraUnsupported => 'Keine Kamera gefunden.';

  @override
  String get cameraError => 'Die Kamera geht gerade nicht.';

  @override
  String get cameraFaultHint => 'Nimm den Knopf unten.';

  @override
  String get cameraRetry => 'Noch mal versuchen';

  @override
  String get verdictYes => 'JA';

  @override
  String get verdictAlreadyIn => 'SCHON\nDRIN';

  @override
  String get verdictOtherEvent => 'FALSCHES\nEVENT';

  @override
  String get verdictOtherDay => 'FALSCHER\nTAG';

  @override
  String get verdictNotValid => 'UNGÜLTIG';

  @override
  String get verdictNoTicket => 'KEIN\nTICKET';

  @override
  String get verdictNotChecked => 'NICHT\nGEPRÜFT';

  @override
  String get verdictNotInList => 'NICHT\nGEFUNDEN';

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
    return '$event beginnt am $date.';
  }

  @override
  String detailOtherDay(String event) {
    return '$event ist an einem anderen Tag.';
  }

  @override
  String get detailWithdrawn => 'Dieses Ticket gibt es nicht mehr.';

  @override
  String get detailCancelled => 'Das Event ist abgesagt.';

  @override
  String get detailHeld =>
      'Für dieses Event gibt es gerade keinen Einlass. Frag bei den Veranstaltern.';

  @override
  String get detailOver => 'Das Event ist vorbei.';

  @override
  String get detailOutdatedCode => 'Es gibt einen neueren Code.';

  @override
  String get detailListInvalid => 'Laut Ticketliste ungültig.';

  @override
  String get detailNoTicket => 'Der Code ist nicht von Kadenz.';

  @override
  String get detailTypedUnknown => 'Den Code gibt es nicht. Vertippt?';

  @override
  String get detailServerSilent => 'Kadenz antwortet gerade nicht.';

  @override
  String get detailNoList => 'Kein Netz, keine Ticketliste.';

  @override
  String get detailListTooOld => 'Kein Netz, Ticketliste zu alt.';

  @override
  String get detailNotAllowed =>
      'Für das Event von eben bist Du nicht mehr eingetragen. Frag bei den Veranstaltern.';

  @override
  String get detailUnknownAnswer => 'Die App versteht die Antwort nicht.';

  @override
  String get detailEventGone =>
      'Das Event gibt es nicht mehr. Wähl unter „Mehr“ ein anderes.';

  @override
  String get detailCodeNeedsNetwork => 'Ohne Netz kannst Du nur scannen.';

  @override
  String detailNotInList(String time) {
    return 'Vielleicht erst nach $time Uhr gebucht.';
  }

  @override
  String get sayAlreadyIn =>
      '„Mit dem Ticket ist schon jemand drin. Hast Du noch eins?“';

  @override
  String get sayOtherEvent =>
      '„Das Ticket ist für ein anderes Event. Hast Du noch eins?“';

  @override
  String sayOtherDayFrom(String date) {
    return '„Dein Ticket gilt erst am $date. Heute leider noch nicht.“';
  }

  @override
  String get sayOtherDay =>
      '„Dein Ticket ist leider für einen anderen Tag. Hast Du noch eins?“';

  @override
  String get sayNotValid =>
      '„Das Ticket gilt leider nicht. Schau bitte mal in Deine Mails.“';

  @override
  String get sayNoTicket =>
      '„Der Code passt hier nicht. Hast Du die Mail mit dem Ticket?“';

  @override
  String get sayNotChecked => '„Moment bitte, halt das Ticket noch kurz hin.“';

  @override
  String get sayNotInList =>
      '„Stell Dich bitte kurz an die Seite, ich frag nach.“';

  @override
  String get sayOldCode =>
      '„Das ist ein alter Code. Hast Du eine neuere Mail?“';

  @override
  String get sayCancelled =>
      '„Das Event ist leider abgesagt. Schau bitte in Deine Mails.“';

  @override
  String get sayBlocked =>
      '„Gerade darf ich niemanden reinlassen. Ich frag kurz nach.“';

  @override
  String get noteRetrying => 'Die App versucht es von allein weiter.';

  @override
  String get noteStamp => 'Stempel auf der Hand? Dann rein.';

  @override
  String get noteNotYet => 'Noch nicht einlassen. Scann noch mal.';

  @override
  String get noteScanAgain => 'Scann noch mal.';

  @override
  String get noteScanWithNetwork =>
      'Frag bei den Veranstaltern. Sobald Netz da ist, scann noch mal.';

  @override
  String noteCheckedWithList(String time) {
    return 'Ohne Netz geprüft, Stand $time Uhr. Darum kein Name.';
  }

  @override
  String get stripNext => 'Nächstes Ticket hier ins Bild';

  @override
  String get stripKeep => 'Ticket hier im Bild lassen';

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
  String get searchMore => 'Es gibt mehr Treffer. Tipp mehr Buchstaben.';

  @override
  String get searchNoNetwork =>
      'Kein Netz. Versuch es noch mal, sobald Netz da ist.';

  @override
  String get searchNoAnswer =>
      'Kadenz antwortet gerade nicht. Versuch es noch mal.';

  @override
  String get searchOtherDay => 'Falscher Tag. Das Ticket gilt heute nicht.';

  @override
  String get searchGone =>
      'Dieses Ticket gibt es nicht mehr. Such noch mal nach dem Namen.';

  @override
  String get searchFailed => 'Das hat nicht geklappt. Versuch es noch mal.';

  @override
  String doublesPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sind nachgetragen.',
      one: '1 ist nachgetragen.',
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
      other: '$count wurden abgelehnt.',
      one: '$count wurde abgelehnt.',
    );
    return '$_temp0';
  }

  @override
  String get doublesBody =>
      'Ohne Netz wissen zwei Handys nichts voneinander. Wegen doppelter Tickets musst Du nichts tun.';

  @override
  String get doublesRefusedBody =>
      'Kadenz hat nicht alle Tickets angenommen. Die Leute sind aber schon durch die Tür. Sag den Veranstaltern Bescheid.';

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
  String get reasonNotEligible => 'Ungültig';

  @override
  String get reasonDoorClosed => 'Falscher Tag';

  @override
  String get reasonUnknown => 'Unbekanntes Ticket';

  @override
  String get reasonOther => 'Nicht angenommen';

  @override
  String get keepScanning => 'Weiterscannen';

  @override
  String get moreRecent => 'Zuletzt';

  @override
  String get moreRecentEmpty => 'Noch nichts.';

  @override
  String get moreSounds => 'So klingt es';

  @override
  String get moreSoundNo => 'NEIN';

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
  String get moreReady => 'Geht auch ohne Netz';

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
  String get moreNotReady => 'Geht noch nicht ohne Netz';

  @override
  String get moreNotReadyDetail =>
      'Tipp hier und lade die Ticketliste, solange Du Netz hast.';

  @override
  String moreListRejected(String reason) {
    return 'Neue Ticketliste abgelehnt. $reason';
  }

  @override
  String moreWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Leute sind noch nicht nachgetragen.',
      one: '1 Person ist noch nicht nachgetragen.',
    );
    return '$_temp0';
  }

  @override
  String get signOutWaitingBody =>
      'Noch sind nicht alle Leute nachgetragen. Nach dem Abmelden geht das erst, wenn Du Dich hier wieder mit diesem Account anmeldest.';

  @override
  String get wayIn => 'Rein';

  @override
  String get wayOut => 'Raus';

  @override
  String wayNow(String way) {
    return 'Richtung: $way';
  }

  @override
  String get verdictWentOut => 'RAUS';

  @override
  String get verdictJustLeft => 'GERADE\nERST RAUS';

  @override
  String get verdictAlreadyOut => 'SCHON\nDRAUSSEN';

  @override
  String get verdictNotInYet => 'WAR NOCH\nNICHT DRIN';

  @override
  String get verdictNoReentry => 'NICHT\nWIEDER REIN';

  @override
  String get verdictNoExit => 'KEIN\nRAUS-SCAN';

  @override
  String get resultBack => 'Wieder da';

  @override
  String get sayBye => '„Bis gleich!“';

  @override
  String get actionGoesOut => 'Von drinnen, geht raus';

  @override
  String get actionComeInAnyway => 'Doch rein';

  @override
  String get detailJustLeft => 'Mit dem Ticket ist eben jemand rausgegangen.';

  @override
  String get sayJustLeft => '„Warst Du das gerade?“';

  @override
  String get detailAlreadyOut => 'Mit dem Ticket ist schon jemand draußen.';

  @override
  String get detailNotInYet => 'Mit dem Ticket war noch niemand drin.';

  @override
  String get noteNoReentry => 'Heute kommt niemand wieder rein.';

  @override
  String get sayNoReentry => '„Heute geht es leider nicht wieder rein.“';

  @override
  String get detailNoExitStamp =>
      'Raus geht es hier mit Stempel, nicht mit Scan.';

  @override
  String get noteStampOut => 'Gib einen Stempel auf die Hand.';

  @override
  String get detailNoExitNone => 'Hier wird niemand rausgescannt.';

  @override
  String get detailNoExitTicket => 'Dieses Ticket kannst Du nicht rausscannen.';

  @override
  String noteStampUntil(String time) {
    return 'Stempel von vor $time Uhr gilt.';
  }

  @override
  String get detailScanAgain => 'Dieser Scan zählt nicht.';

  @override
  String get detailAppTooOld =>
      'Diese App ist zu alt dafür. Hol Dir das Update.';

  @override
  String scannerOfTotalLetIn(int total) {
    return 'von $total eingelassen';
  }

  @override
  String scannerCountLabelLetIn(int inside, int total) {
    return '$inside von $total eingelassen';
  }

  @override
  String countLetIn(int count) {
    return '$count eingelassen';
  }

  @override
  String countInsideNow(int count) {
    return '$count gerade drin';
  }

  @override
  String get noteNotForFire => 'Keine Zählung für den Brandschutz.';

  @override
  String get placeHeadline => 'Vorn oder hinten?';

  @override
  String get placeLead => 'Sag der App, wo Du stehst. Dann stimmt die Antwort.';

  @override
  String get placeDoor => 'Einlass';

  @override
  String get placeDoorHint => 'Tickets und Pässe';

  @override
  String get placeBackstage => 'Backstage';

  @override
  String get placePit => 'Fotograben';

  @override
  String get placePassHint => 'Nur Pässe';

  @override
  String get placeChange => 'Wechseln';

  @override
  String placeNow(String place) {
    return 'Du stehst: $place';
  }

  @override
  String get scannerHintPass => 'Halt den Pass vor die Kamera.';

  @override
  String get stripNextPass => 'Nächsten Pass hier ins Bild';

  @override
  String get passKindAct => 'Act';

  @override
  String get passKindCrew => 'Crew';

  @override
  String get passKindPress => 'Presse';

  @override
  String get passCompanion => 'Begleitung';

  @override
  String passCompanionOf(String name) {
    return 'Begleitung von $name';
  }

  @override
  String passGoodFor(String areas) {
    return 'Gilt für $areas';
  }

  @override
  String passNotFor(String areas) {
    return 'Gilt nicht für $areas';
  }

  @override
  String get verdictFrontOnly => 'NUR\nVORN';

  @override
  String get detailFrontOnlyBackstage => 'Der Pass gilt nicht für Backstage.';

  @override
  String get detailFrontOnlyPit => 'Der Pass gilt nicht für den Fotograben.';

  @override
  String get sayFrontOnly => '„Hier kommst Du damit nicht durch. Vorn schon.“';

  @override
  String get verdictNotYet => 'NOCH\nNICHT';

  @override
  String detailNotYet(String when) {
    return 'Der Pass gilt ab $when.';
  }

  @override
  String sayNotYet(String when) {
    return '„Du bist zu früh. Ab $when geht’s.“';
  }

  @override
  String get verdictOver => 'VORBEI';

  @override
  String detailPassOver(String when) {
    return 'Der Pass galt bis $when.';
  }

  @override
  String get sayPassOver => '„Der Pass ist abgelaufen. Wen suchst Du?“';

  @override
  String get detailPassEnded => 'Dieser Pass gilt nicht mehr.';

  @override
  String get sayPassEnded => '„Der gilt nicht mehr. Hast Du einen neuen Link?“';

  @override
  String get notePassEnded => 'Kein neuer Link? Such nach dem Namen.';

  @override
  String detailPassOtherEvent(String event) {
    return 'Der Pass gilt nicht für $event.';
  }

  @override
  String get sayPassOtherEvent =>
      '„Der Pass ist für ein anderes Event. Hast Du noch einen?“';

  @override
  String get verdictPassOnly => 'NUR MIT\nPASS';

  @override
  String get detailPassOnly => 'Das ist ein Ticket. Es bleibt gültig.';

  @override
  String get sayPassOnly => '„Mit dem Ticket bitte vorn rein.“';

  @override
  String notePassFromList(String time) {
    return 'Ohne Netz geprüft, Stand $time Uhr. Darum kein Name.';
  }

  @override
  String passWhen(String day, String time) {
    return '$day, $time Uhr';
  }

  @override
  String listAnd(String first, String last) {
    return '$first und $last';
  }

  @override
  String get searchGuest => 'Gast';

  @override
  String get searchCompanion => 'Begleitung';

  @override
  String searchCompanionNumber(int number) {
    return 'Begleitung $number';
  }

  @override
  String get searchPass => 'Pass';

  @override
  String searchConfirmTitle(String name) {
    return '$name einlassen?';
  }

  @override
  String get searchConfirmBody => 'Frag nach dem Namen.';

  @override
  String get searchUsed =>
      'Für die Einladung gibt es schon ein Ticket. Such noch mal nach dem Namen.';

  @override
  String get searchEnded =>
      'Die Einladung gilt nicht mehr. Frag bei den Veranstaltern.';

  @override
  String get searchPaused =>
      'Gerade kein Einlass für Gäste. Frag bei den Veranstaltern.';

  @override
  String get searchWasIn => 'schon eingelassen';

  @override
  String searchWasInAt(String time) {
    return 'eingelassen um $time Uhr';
  }

  @override
  String get searchAtExit =>
      'Die Suche lässt nur ein, auch wenn Du auf „Raus“ stehst.';

  @override
  String get searchPassesOnly => 'Hier gelten nur Pässe.';

  @override
  String searchNameLetInLabel(String name) {
    return '$name einlassen';
  }

  @override
  String get scannerTypeCode => 'Code tippen';

  @override
  String get searchOfflineCode => 'Ohne Netz geht nur ein Code.';

  @override
  String get searchWhereBefore => 'noch nicht drin';

  @override
  String get searchWhereIn => 'drin';

  @override
  String get searchWhereOut => 'draußen';

  @override
  String get searchLetOut => 'Rauslassen';

  @override
  String searchLetOutLabel(String name, int number) {
    return '$name, Ticket $number rauslassen';
  }

  @override
  String searchConfirmOutTitle(String name) {
    return '$name rauslassen?';
  }

  @override
  String get noteTypedNotKept =>
      'Nicht gespeichert. Tipp den Code noch mal, sobald Netz da ist.';

  @override
  String get noteTypedAgain => 'Nicht gespeichert. Tipp den Code noch mal.';

  @override
  String get chipTie => 'Chip zuordnen';

  @override
  String chipTieLabel(String name) {
    return '$name: Chip zuordnen';
  }

  @override
  String get chipHold => 'Halt den Chip ans Handy.';

  @override
  String get chipReplaces => 'Der alte Chip gilt dann nicht mehr.';

  @override
  String get chipTying => 'Wird zugeordnet.';

  @override
  String get chipTied => 'Chip zugeordnet.';

  @override
  String get chipTiedHint =>
      'Er gilt jetzt wie das Ticket. Handys ohne Netz kennen ihn noch nicht.';

  @override
  String get chipUndo => 'Rückgängig';

  @override
  String get chipUndone =>
      'Rückgängig gemacht. Das Ticket hat jetzt keinen Chip.';

  @override
  String get chipDone => 'Fertig';

  @override
  String get chipNotFit => 'Dieser Chip passt nicht. Nimm einen anderen.';

  @override
  String get chipTaken =>
      'Der Chip gehört schon zu einem anderen Ticket. Nimm einen anderen.';

  @override
  String get chipTicketOut =>
      'Für dieses Ticket geht kein Chip mehr. Scann es noch mal.';

  @override
  String get chipNotIn =>
      'Erst einlassen, dann zuordnen. Scann das Ticket noch mal.';

  @override
  String get chipNoNetwork =>
      'Ohne Netz kannst Du keinen Chip zuordnen. Scann einfach weiter.';

  @override
  String get chipNoAnswer =>
      'Kadenz antwortet gerade nicht. Halt den Chip noch mal dran.';

  @override
  String get chipFailed =>
      'Das hat nicht geklappt. Das Ticket gilt auch ohne Chip.';

  @override
  String get chipRead => 'Chip gelesen. Schau in die App.';

  @override
  String get chipScan => 'Chip lesen';

  @override
  String get detailChipUnknown => 'Der Chip gehört zu keinem Ticket.';

  @override
  String detailChipNotInList(String time) {
    return 'Vielleicht erst nach $time Uhr zugeordnet.';
  }

  @override
  String get sayShowTicket => '„Zeig mir bitte Dein Ticket.“';

  @override
  String get noteScanTicket => 'Scann das Ticket.';

  @override
  String get noteOrByName => 'Oder such den Namen.';

  @override
  String get noteChipNotInList =>
      'Scann das Ticket. Mit Netz lädt die App eine neue Ticketliste.';

  @override
  String get chipEnd => 'Chip entfernen';

  @override
  String chipEndLabel(String name, int number) {
    return '$name, Ticket $number: Chip entfernen';
  }

  @override
  String chipEndTitle(String name) {
    return 'Chip von $name entfernen?';
  }

  @override
  String get chipEndBody => 'Das Ticket gilt weiter, der Chip nicht mehr.';

  @override
  String get chipEnded => 'Chip entfernt.';

  @override
  String get moreChips => 'Chips';

  @override
  String get moreChipsReady => 'Dieses Handy liest Chips.';

  @override
  String get moreChipsOff =>
      'NFC ist aus. Schalt es in den Einstellungen des Handys ein, um Chips zu lesen.';

  @override
  String get moreChipsNone => 'Dieses Handy kann keine Chips lesen.';

  @override
  String get doublesTicketPlain => 'Ein Ticket';

  @override
  String get chipTakenAsk =>
      'Der Chip gehört zu einem anderen Ticket. Dort entfernen und hier zuordnen?';

  @override
  String get chipMove => 'Hier zuordnen';

  @override
  String get chipOther => 'Anderen Chip nehmen';

  @override
  String get chipEndAsk => 'Diesen Chip entfernen?';

  @override
  String get chipEndedHint =>
      'Handys ohne Netz nehmen ihn noch an, bis sie wieder Netz haben.';

  @override
  String get reasonChipEnded => 'Chip galt nicht mehr';

  @override
  String get chipNotShown => 'Scann das Ticket und tipp auf „Chip zuordnen“.';

  @override
  String get resultSameAgain => 'Dasselbe Ticket noch einmal';
}
