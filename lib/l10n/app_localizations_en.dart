// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kadenz Scanner';

  @override
  String get settingsLicenses => 'Open-source licenses';

  @override
  String get loginEmail => 'Email';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get scannerManualEntryTitle => 'Manual code entry';

  @override
  String get scannerManualEntryHelp =>
      'Type the printed code (TIX-XXXXXXXX) and tap Validate.';

  @override
  String get scannerManualEntryHint => 'TIX-XXXXXXXX';

  @override
  String get scannerManualEntryCancel => 'Cancel';

  @override
  String get scannerManualEntryValidate => 'Validate';

  @override
  String get manifestRejectionSignatureInvalid =>
      'The list was changed on its way.';

  @override
  String get manifestRejectionSignatureMissing =>
      'The list is not signed by Kadenz.';

  @override
  String get manifestRejectionSignatureUnknownKey =>
      'This app does not know the signature. Get the new version.';

  @override
  String get manifestRejectionMalformed => 'The list cannot be read.';

  @override
  String get manifestRejectionWrongEvent =>
      'The list belongs to another event.';

  @override
  String get offlineManifestUnverified =>
      'This app cannot check yet whether the list is from Kadenz.';

  @override
  String get buildRefused =>
      'This version of the app is not safe and will not start. Get the new version.';

  @override
  String get splashLabel => 'Kadenz door check';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get gotIt => 'Got it';

  @override
  String get loading => 'Loading';

  @override
  String get signOut => 'Sign out';

  @override
  String get loginHeadline => 'Who’s on\nthe door?';

  @override
  String get loginLead => 'Sign in with your Kadenz account.';

  @override
  String get loginShow => 'Show';

  @override
  String get loginHide => 'Hide';

  @override
  String get loginForgot => 'Forgot password';

  @override
  String get loginForgotBody =>
      'Reset it on the web at kadenz.live, then sign in here.';

  @override
  String get loginWrong => 'Email or password is wrong.';

  @override
  String get loginNoNetwork => 'No network. You need one to sign in.';

  @override
  String get loginFailed => 'Signing in didn’t work. Try again.';

  @override
  String get loginTooMany => 'Too many tries. Wait a moment.';

  @override
  String get loginLocked => 'Your account is locked for now. Check your email.';

  @override
  String get codeHeadline => 'Six more digits.';

  @override
  String get codeLead =>
      'They’re in your authenticator app. After the last one it carries on by itself.';

  @override
  String get codeFieldLabel => 'Six-digit code';

  @override
  String get codeOtherWay => 'Confirm another way';

  @override
  String get codeWrong => 'That code is wrong. Use the new one from the app.';

  @override
  String get codeExpired => 'That took too long. Enter your password again.';

  @override
  String get codeUnreadable =>
      'Your authenticator app no longer matches. Set it up again on the web.';

  @override
  String get recoveryHeadline => 'Your recovery code.';

  @override
  String get recoveryLead => 'Each one works once.';

  @override
  String get recoveryLabel => 'Recovery code';

  @override
  String get recoveryConfirm => 'Confirm';

  @override
  String get recoveryUseApp => 'Use the code from the app';

  @override
  String get passkeyHeadline => 'Passkeys don’t work here yet.';

  @override
  String get passkeyBody =>
      'Sign in another way: set up an authenticator app in Kadenz on the web, then it works here.';

  @override
  String get reloginHeadline => 'Sign in\nagain.';

  @override
  String get reloginLead => 'Your 24 hours are up.';

  @override
  String reloginWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries are still on this phone and are sent afterwards.',
      one: '1 entry is still on this phone and is sent afterwards.',
    );
    return '$_temp0';
  }

  @override
  String get reloginButton => 'Sign in and keep scanning';

  @override
  String get sessionHeadline => 'Sign in\nonce more.';

  @override
  String sessionBody(String time) {
    return 'Otherwise you’ll be signed out at $time, in the middle of the door. A sign-in lasts 24 hours.';
  }

  @override
  String get sessionNow => 'Sign in again';

  @override
  String get sessionLater => 'Later';

  @override
  String get eventsHeadline => 'Where’s your\ndoor today?';

  @override
  String eventsToday(String date) {
    return 'Today, $date';
  }

  @override
  String get eventsEarlier => 'Started earlier';

  @override
  String get eventsLater => 'Later';

  @override
  String eventVenueTime(String venue, String time) {
    return '$venue, $time';
  }

  @override
  String eventTime(String time) {
    return '$time';
  }

  @override
  String eventTickets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$_temp0';
  }

  @override
  String get dateLong => 'EEEE d MMMM';

  @override
  String get dateShort => 'EEE d MMMM';

  @override
  String get eventsNoneHeadline => 'No door for\nyou yet.';

  @override
  String get eventsNoneBody =>
      'You aren’t down for the door at any event. The promoter does that.';

  @override
  String get eventsNoneTell => 'Give them this address:';

  @override
  String get eventsReload => 'Check again';

  @override
  String get eventsStored => 'No network. This is the list from earlier.';

  @override
  String get eventsNoNetwork => 'No network.';

  @override
  String get eventsNoAnswer => 'Kadenz isn’t answering right now.';

  @override
  String scannerOfTotal(int total) {
    return 'of $total in';
  }

  @override
  String scannerCountLabel(int inside, int total) {
    return '$inside of $total in';
  }

  @override
  String get scannerTorch => 'Light';

  @override
  String get scannerNameOrCode => 'Name or code';

  @override
  String get scannerNameNeedsNetwork => 'Name needs network';

  @override
  String get scannerMore => 'More';

  @override
  String get scannerHint => 'Hold the ticket in front of the camera.';

  @override
  String get scannerChecking => 'Checking';

  @override
  String get offlineTitle => 'No network. Just keep scanning.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries are waiting here and are sent later by itself.',
      one: '1 entry is waiting here and is sent later by itself.',
      zero: 'Who you let in is sent later by itself.',
    );
    return '$_temp0';
  }

  @override
  String get offlineNoList => 'No network. There’s no list on this phone yet.';

  @override
  String get backTitle => 'The network is back.';

  @override
  String backSending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries are being sent. You can keep scanning.',
      one: '1 entry is being sent. You can keep scanning.',
    );
    return '$_temp0';
  }

  @override
  String get cameraDenied => 'The app may not use the camera.';

  @override
  String get cameraDeniedHint => 'Allow the camera in your phone’s settings.';

  @override
  String get cameraUnsupported => 'No camera available';

  @override
  String get cameraError => 'Camera error';

  @override
  String get cameraFaultHint => 'Use “Name or code”.';

  @override
  String get cameraRetry => 'Try again';

  @override
  String get verdictYes => 'YES';

  @override
  String get verdictAlreadyIn => 'ALREADY\nIN';

  @override
  String get verdictOtherEvent => 'OTHER\nEVENT';

  @override
  String get verdictOtherDay => 'OTHER\nDAY';

  @override
  String get verdictNotValid => 'NOT\nVALID';

  @override
  String get verdictNoTicket => 'NOT A\nTICKET';

  @override
  String get verdictNotChecked => 'NOT\nCHECKED';

  @override
  String get verdictNotInList => 'NOT ON\nTHE LIST';

  @override
  String get resultOnePerson => '1 person';

  @override
  String resultTicketNumber(int number) {
    return 'Ticket $number';
  }

  @override
  String resultHolderTicket(String name, int number) {
    return '$name, ticket $number';
  }

  @override
  String resultGuestOf(String name) {
    return 'Guest of $name';
  }

  @override
  String resultSince(String time) {
    return 'Since $time';
  }

  @override
  String detailOtherEvent(String event) {
    return 'This ticket isn’t for $event.';
  }

  @override
  String detailOtherDayFrom(String event, String date) {
    return '$event starts on $date.';
  }

  @override
  String detailOtherDay(String event) {
    return '$event isn’t today.';
  }

  @override
  String get detailWithdrawn => 'Returned or ended.';

  @override
  String get detailCancelled => 'The event is cancelled.';

  @override
  String get detailHeld => 'There’s no entry for this event right now.';

  @override
  String get detailOver => 'Entry has closed.';

  @override
  String get detailOutdatedCode => 'This is an old code.';

  @override
  String get detailListInvalid => 'The list says: not valid.';

  @override
  String get detailNoTicket => 'This code isn’t from Kadenz.';

  @override
  String get detailTypedUnknown => 'There’s no such code here.';

  @override
  String get detailServerSilent => 'Kadenz isn’t answering right now.';

  @override
  String get detailNoList =>
      'No network, and there’s no list on this phone yet.';

  @override
  String get detailListTooOld => 'No network, and the list is too old.';

  @override
  String get detailNotAllowed => 'You aren’t down for the door at this event.';

  @override
  String get detailUnknownAnswer => 'This app can’t read the answer.';

  @override
  String get detailEventGone => 'This event is gone. Choose it again.';

  @override
  String get detailCodeNeedsNetwork => 'Typed codes need a network.';

  @override
  String detailNotInList(String time) {
    return 'Maybe booked after $time.';
  }

  @override
  String get sayAlreadyIn =>
      '“Someone is already in with this ticket. Do you have a second one?”';

  @override
  String get sayOtherEvent =>
      '“That’s for another event. See if you have another one.”';

  @override
  String sayOtherDayFrom(String weekday) {
    return '“Your ticket is for $weekday. It won’t get you in today.”';
  }

  @override
  String get sayOtherDay =>
      '“Your ticket is for another day. It won’t get you in today.”';

  @override
  String get sayNotValid =>
      '“Your ticket is no longer valid. Please check your email, it says more.”';

  @override
  String get sayNoTicket =>
      '“That’s a different code. Do you have the email with the ticket?”';

  @override
  String get sayNotChecked => '“One moment, please leave your phone here.”';

  @override
  String get sayNotInList => '“Please step aside for a moment, I’ll ask.”';

  @override
  String get noteRetrying => 'The app keeps trying by itself.';

  @override
  String get noteStamp => 'Stamp on the hand? Let them in.';

  @override
  String get noteNotYet => 'Don’t let them in yet.';

  @override
  String get noteScanAgain => 'Scan it again.';

  @override
  String get noteScanWithNetwork => 'Scan again once there’s a network.';

  @override
  String noteCheckedWithList(String time) {
    return 'Checked with the list from $time. It holds no names.';
  }

  @override
  String get stripNext => 'Next ticket in view here';

  @override
  String get stripKeep => 'Keep the phone in view here';

  @override
  String countInside(int count) {
    return '$count in';
  }

  @override
  String get searchBack => 'Back to scanning';

  @override
  String get searchHint => 'Three letters are enough.';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchCheckCode => 'Check code';

  @override
  String get searchLetIn => 'Let in';

  @override
  String searchLetInLabel(String name, int number) {
    return 'Let in $name, ticket $number';
  }

  @override
  String searchInSince(String time) {
    return 'in since $time';
  }

  @override
  String get searchIn => 'already in';

  @override
  String get searchNobody => 'Nobody by that name.';

  @override
  String get searchAsk => '“Which one of you booked?”';

  @override
  String get searchNobodyBody =>
      'All tickets of a booking are under one name. The code on the ticket works too.';

  @override
  String get searchMore => 'There are more matches. Type more of the name.';

  @override
  String get searchNoNetwork => 'No network. The search needs one.';

  @override
  String get searchNoAnswer => 'Kadenz isn’t answering. Tap again.';

  @override
  String get searchOtherDay => 'There’s no entry for it today.';

  @override
  String get searchGone => 'That ticket is gone.';

  @override
  String get searchFailed => 'That didn’t work.';

  @override
  String doublesPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are fine.',
      one: '1 is fine.',
    );
    return '$_temp0';
  }

  @override
  String doublesDouble(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count were double.',
      one: '1 was double.',
    );
    return '$_temp0';
  }

  @override
  String doublesRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count don’t fit.',
      one: '1 doesn’t fit.',
    );
    return '$_temp0';
  }

  @override
  String get doublesBody =>
      'Without a network two phones couldn’t know about each other. The people are in, there’s nothing for you to do.';

  @override
  String get doublesRefusedBody =>
      'Kadenz didn’t accept some entries. Tell the promoter.';

  @override
  String doublesTicket(String suffix) {
    return 'Ticket …$suffix';
  }

  @override
  String doublesOtherPhone(String time) {
    return '$time on another phone';
  }

  @override
  String doublesHere(String time) {
    return '$time here';
  }

  @override
  String get reasonNotEligible => 'Ticket not valid';

  @override
  String get reasonDoorClosed => 'Another day';

  @override
  String get reasonUnknown => 'Unknown ticket';

  @override
  String get reasonOther => 'Not accepted';

  @override
  String get keepScanning => 'Keep scanning';

  @override
  String get moreRecent => 'Recent';

  @override
  String get moreRecentEmpty => 'Nothing yet.';

  @override
  String get moreSounds => 'How it sounds';

  @override
  String get moreSoundNo => 'No';

  @override
  String get moreDoor => 'Door';

  @override
  String get moreOtherEvent => 'Another event';

  @override
  String moreNow(String value) {
    return 'Now: $value';
  }

  @override
  String get moreOtherCamera => 'Other camera';

  @override
  String get moreCameraBack => 'back';

  @override
  String get moreCameraFront => 'front';

  @override
  String get moreReady => 'Ready without network';

  @override
  String moreReadyDetail(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tickets',
      one: '1 ticket',
    );
    return '$_temp0 on this phone, as of $time';
  }

  @override
  String get moreNotReady => 'Not ready without network yet';

  @override
  String get moreNotReadyDetail => 'The list isn’t loaded. Tap to load it.';

  @override
  String moreListRejected(String reason) {
    return 'New list refused: $reason';
  }

  @override
  String moreWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries are still waiting on the phone.',
      one: '1 entry is still waiting on the phone.',
    );
    return '$_temp0';
  }

  @override
  String get signOutWaitingBody =>
      'Entries are still waiting on this phone. They are only sent once you sign in with this account again.';
}
