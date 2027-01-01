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
  String get settingsLicenses => 'Open-source licences';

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
      'It was changed on the way. Load it again.';

  @override
  String get manifestRejectionSignatureMissing =>
      'It isn’t signed by Kadenz. Load it again.';

  @override
  String get manifestRejectionSignatureUnknownKey =>
      'This app is too old for it. Get the update.';

  @override
  String get manifestRejectionMalformed => 'It can’t be read. Load it again.';

  @override
  String get manifestRejectionWrongEvent =>
      'It belongs to another event. Load it again.';

  @override
  String get offlineManifestUnverified =>
      'This app can’t check yet whether the ticket list is genuine. You can still scan.';

  @override
  String get buildRefused =>
      'This version of the app isn’t safe and won’t start. Get the update.';

  @override
  String get fieldMissing => 'This is still empty.';

  @override
  String get stripHeld => 'Answer held. Tap to close.';

  @override
  String searchAdmitted(String time) {
    return 'YES, in since $time';
  }

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
    );
    return '$_temp0';
  }

  @override
  String get moreReloadHint => 'Tap to reload.';

  @override
  String get moreListLoaded => 'Ticket list loaded.';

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
  String get loginForgotBody => 'Reset it at kadenz.live, then sign in here.';

  @override
  String get loginWrong => 'Email or password is wrong.';

  @override
  String get loginNoNetwork => 'No signal. You need it to sign in.';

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
  String get codeOtherWay => 'Use a recovery code';

  @override
  String get codeWrong => 'That code is wrong. Use the new one from the app.';

  @override
  String get codeExpired => 'That took too long. Enter your password again.';

  @override
  String get codeUnreadable =>
      'Your authenticator app no longer matches. Set it up again at kadenz.live.';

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
      'Set up an authenticator app at kadenz.live. Then you can sign in here.';

  @override
  String get reloginHeadline => 'Sign in\nagain.';

  @override
  String get reloginLead => 'You’re signed out. A sign-in lasts 24 hours.';

  @override
  String reloginWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count people aren’t logged yet. The app does that once you’re signed in.',
      one:
          '1 person isn’t logged yet. The app does that once you’re signed in.',
    );
    return '$_temp0';
  }

  @override
  String get reloginButton => 'Sign in and keep scanning';

  @override
  String get sessionHeadline => 'Sign in\nagain.';

  @override
  String sessionBody(String time) {
    return 'Otherwise you’ll be signed out at $time, with people still coming in. A sign-in lasts 24 hours.';
  }

  @override
  String get sessionNow => 'Sign in again';

  @override
  String get sessionLater => 'Later';

  @override
  String get eventsHeadline => 'Which door\nare you on?';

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
      'You’re not down for the door at any event. The promoter can add you.';

  @override
  String get eventsNoneTell => 'Give them this email address:';

  @override
  String get eventsReload => 'Check again';

  @override
  String get eventsStored => 'No signal. These are the events from last time.';

  @override
  String get eventsNoNetwork => 'No signal.';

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
  String get scannerNameNeedsNetwork => 'Search needs signal';

  @override
  String get scannerMore => 'More';

  @override
  String get scannerHint => 'Hold the ticket in front of the camera.';

  @override
  String get scannerChecking => 'Checking';

  @override
  String get offlineTitle => 'No signal. Just keep scanning.';

  @override
  String offlineWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The app will log $count people later.',
      one: 'The app will log 1 person later.',
      zero: 'The app remembers who you let in.',
    );
    return '$_temp0';
  }

  @override
  String get offlineNoList =>
      'No signal, no ticket list. Find some signal first.';

  @override
  String get backTitle => 'Signal’s back.';

  @override
  String backSending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keep scanning. The app is logging $count people.',
      one: 'Keep scanning. The app is logging 1 person.',
    );
    return '$_temp0';
  }

  @override
  String get cameraDenied => 'The app isn’t allowed to use the camera.';

  @override
  String get cameraDeniedHint => 'Allow the camera in your phone’s settings.';

  @override
  String get cameraUnsupported => 'No camera found.';

  @override
  String get cameraError => 'The camera isn’t working.';

  @override
  String get cameraFaultHint => 'Use the button below.';

  @override
  String get cameraRetry => 'Try again';

  @override
  String get verdictYes => 'YES';

  @override
  String get verdictAlreadyIn => 'ALREADY\nIN';

  @override
  String get verdictOtherEvent => 'WRONG\nEVENT';

  @override
  String get verdictOtherDay => 'WRONG\nDAY';

  @override
  String get verdictNotValid => 'NOT\nVALID';

  @override
  String get verdictNoTicket => 'NO\nTICKET';

  @override
  String get verdictNotChecked => 'NOT\nCHECKED';

  @override
  String get verdictNotInList => 'NOT\nFOUND';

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
    return '$event is on another day.';
  }

  @override
  String get detailWithdrawn => 'This ticket no longer exists.';

  @override
  String get detailCancelled => 'The event is cancelled.';

  @override
  String get detailHeld =>
      'There’s no entry for this event right now. Ask the promoter.';

  @override
  String get detailOver => 'The event is over.';

  @override
  String get detailOutdatedCode => 'There’s a newer code.';

  @override
  String get detailListInvalid => 'Invalid on the ticket list.';

  @override
  String get detailNoTicket => 'This code isn’t from Kadenz.';

  @override
  String get detailTypedUnknown => 'No such code. Typo?';

  @override
  String get detailServerSilent => 'Kadenz isn’t answering right now.';

  @override
  String get detailNoList => 'No signal, no ticket list.';

  @override
  String get detailListTooOld => 'No signal, ticket list too old.';

  @override
  String get detailNotAllowed =>
      'You’re no longer down for the door at that event. Ask the promoter.';

  @override
  String get detailUnknownAnswer => 'The app doesn’t understand the answer.';

  @override
  String get detailEventGone =>
      'This event is gone. Pick another under “More”.';

  @override
  String get detailCodeNeedsNetwork => 'Without signal you can only scan.';

  @override
  String detailNotInList(String time) {
    return 'Maybe booked after $time.';
  }

  @override
  String get sayAlreadyIn =>
      '“Someone’s already in with this ticket. Do you have another one?”';

  @override
  String get sayOtherEvent =>
      '“This is for a different event. Do you have another ticket?”';

  @override
  String sayOtherDayFrom(String date) {
    return '“Sorry, your ticket is for $date, not for today.”';
  }

  @override
  String get sayOtherDay =>
      '“Sorry, your ticket is for another day. Do you have another one?”';

  @override
  String get sayNotValid =>
      '“Sorry, this ticket isn’t valid. Please check your email.”';

  @override
  String get sayNoTicket =>
      '“This code doesn’t work here. Do you have the email with your ticket?”';

  @override
  String get sayNotChecked => '“One moment, please hold your ticket there.”';

  @override
  String get sayNotInList => '“Please step aside for a moment, I’ll ask.”';

  @override
  String get sayOldCode => '“This is an old code. Do you have a newer email?”';

  @override
  String get sayCancelled =>
      '“Sorry, the event is cancelled. Please check your email.”';

  @override
  String get sayBlocked => '“I can’t let anyone in right now. Let me check.”';

  @override
  String get noteRetrying => 'The app keeps trying by itself.';

  @override
  String get noteStamp => 'Stamp on the hand? Let them in.';

  @override
  String get noteNotYet => 'Don’t let them in yet. Scan again.';

  @override
  String get noteScanAgain => 'Scan again.';

  @override
  String get noteScanWithNetwork =>
      'Ask the promoter. Scan again once there’s signal.';

  @override
  String noteCheckedWithList(String time) {
    return 'Checked without signal, as of $time. That’s why there’s no name.';
  }

  @override
  String get stripNext => 'Hold the next ticket here';

  @override
  String get stripKeep => 'Keep the ticket here';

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
  String get searchNoNetwork => 'No signal. Try again once it’s back.';

  @override
  String get searchNoAnswer => 'Kadenz isn’t answering. Try again.';

  @override
  String get searchOtherDay => 'Wrong day. This ticket isn’t for today.';

  @override
  String get searchGone =>
      'This ticket no longer exists. Search for the name again.';

  @override
  String get searchFailed => 'That didn’t work. Try again.';

  @override
  String doublesPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count logged.',
      one: '$count logged.',
    );
    return '$_temp0';
  }

  @override
  String doublesDouble(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count were scanned twice.',
      one: '$count was scanned twice.',
    );
    return '$_temp0';
  }

  @override
  String doublesRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count were refused.',
      one: '$count was refused.',
    );
    return '$_temp0';
  }

  @override
  String get doublesBody =>
      'Without signal, two phones don’t know about each other. You don’t have to do anything about tickets scanned twice.';

  @override
  String get doublesRefusedBody =>
      'Kadenz didn’t accept every ticket. The people are already through the door. Tell the promoter.';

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
  String get reasonNotEligible => 'Not valid';

  @override
  String get reasonDoorClosed => 'Wrong day';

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
  String get moreSoundNo => 'NO';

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
  String get moreReady => 'Works without signal';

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
  String get moreNotReady => 'Doesn’t work without signal yet';

  @override
  String get moreNotReadyDetail =>
      'Tap here to load the ticket list while you have signal.';

  @override
  String moreListRejected(String reason) {
    return 'New ticket list refused. $reason';
  }

  @override
  String moreWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people aren’t logged yet.',
      one: '1 person isn’t logged yet.',
    );
    return '$_temp0';
  }

  @override
  String get signOutWaitingBody =>
      'Some people aren’t logged yet. If you sign out, that waits until you sign in here with this account again.';

  @override
  String get wayIn => 'In';

  @override
  String get wayOut => 'Out';

  @override
  String wayNow(String way) {
    return 'Direction: $way';
  }

  @override
  String get verdictWentOut => 'OUT';

  @override
  String get verdictJustLeft => 'ONLY JUST\nOUT';

  @override
  String get verdictAlreadyOut => 'ALREADY\nOUT';

  @override
  String get verdictNotInYet => 'NOT IN\nYET';

  @override
  String get verdictNoReentry => 'NO WAY\nBACK IN';

  @override
  String get verdictNoExit => 'NO SCAN\nOUT';

  @override
  String get resultBack => 'Back again';

  @override
  String get sayBye => '“See you in a bit.”';

  @override
  String get actionGoesOut => 'From inside, going out';

  @override
  String get actionComeInAnyway => 'Let in anyway';

  @override
  String get detailJustLeft => 'Someone has just gone out on this ticket.';

  @override
  String get sayJustLeft => '“Was that you just now?”';

  @override
  String get detailAlreadyOut => 'Someone is already out on this ticket.';

  @override
  String get detailNotInYet => 'Nobody has been in on this ticket yet.';

  @override
  String get noteNoReentry => 'Nobody comes back in tonight.';

  @override
  String get sayNoReentry => '“Sorry, there’s no way back in tonight.”';

  @override
  String get detailNoExitStamp => 'Going out here takes a stamp, not a scan.';

  @override
  String get noteStampOut => 'Stamp their hand.';

  @override
  String get detailNoExitNone => 'Nobody is scanned out here.';

  @override
  String get detailNoExitTicket => 'You can’t scan this ticket out.';

  @override
  String noteStampUntil(String time) {
    return 'A stamp from before $time counts.';
  }

  @override
  String get detailScanAgain => 'This scan doesn’t count.';

  @override
  String get detailAppTooOld => 'This app is too old for it. Get the update.';

  @override
  String scannerOfTotalLetIn(int total) {
    return 'of $total let in';
  }

  @override
  String scannerCountLabelLetIn(int inside, int total) {
    return '$inside of $total let in';
  }

  @override
  String countLetIn(int count) {
    return '$count let in';
  }

  @override
  String countInsideNow(int count) {
    return '$count inside now';
  }

  @override
  String get noteNotForFire => 'Not a count for fire safety.';

  @override
  String get placeHeadline => 'Front or back?';

  @override
  String get placeLead =>
      'Tell the app where you are. Then the answer is right.';

  @override
  String get placeDoor => 'Door';

  @override
  String get placeDoorHint => 'Tickets and passes';

  @override
  String get placeBackstage => 'Backstage';

  @override
  String get placePit => 'Photo pit';

  @override
  String get placePassHint => 'Passes only';

  @override
  String get placeChange => 'Change';

  @override
  String placeNow(String place) {
    return 'You are at: $place';
  }

  @override
  String get scannerHintPass => 'Hold the pass in front of the camera.';

  @override
  String get stripNextPass => 'Hold the next pass here';

  @override
  String get passKindAct => 'Act';

  @override
  String get passKindCrew => 'Crew';

  @override
  String get passKindPress => 'Press';

  @override
  String get passCompanion => 'Companion';

  @override
  String passCompanionOf(String name) {
    return 'Companion of $name';
  }

  @override
  String passGoodFor(String areas) {
    return 'Valid for $areas';
  }

  @override
  String passNotFor(String areas) {
    return 'Not valid for $areas';
  }

  @override
  String get verdictFrontOnly => 'FRONT\nONLY';

  @override
  String get detailFrontOnlyBackstage => 'This pass isn’t valid backstage.';

  @override
  String get detailFrontOnlyPit => 'This pass isn’t valid for the photo pit.';

  @override
  String get sayFrontOnly =>
      '“Not this way with that pass. Please use the front.”';

  @override
  String get verdictNotYet => 'NOT\nYET';

  @override
  String detailNotYet(String when) {
    return 'The pass is valid from $when.';
  }

  @override
  String sayNotYet(String when) {
    return '“You’re too early. It works from $when.”';
  }

  @override
  String get verdictOver => 'EXPIRED';

  @override
  String detailPassOver(String when) {
    return 'The pass was valid until $when.';
  }

  @override
  String get sayPassOver => '“This pass has run out. Who are you looking for?”';

  @override
  String get detailPassEnded => 'This pass no longer works.';

  @override
  String get sayPassEnded =>
      '“This one no longer works. Do you have a new link?”';

  @override
  String get notePassEnded => 'No new link? Search for the name.';

  @override
  String detailPassOtherEvent(String event) {
    return 'This pass isn’t for $event.';
  }

  @override
  String get sayPassOtherEvent =>
      '“This pass is for a different event. Do you have another one?”';

  @override
  String get verdictPassOnly => 'PASSES\nONLY';

  @override
  String get detailPassOnly => 'This is a ticket. It stays valid.';

  @override
  String get sayPassOnly => '“Please use the front door with your ticket.”';

  @override
  String notePassFromList(String time) {
    return 'Checked without signal, as of $time. That’s why there’s no name.';
  }

  @override
  String passWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String listAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String get searchGuest => 'Guest';

  @override
  String get searchCompanion => 'Companion';

  @override
  String searchCompanionNumber(int number) {
    return 'Companion $number';
  }

  @override
  String get searchPass => 'Pass';

  @override
  String searchConfirmTitle(String name) {
    return 'Let $name in?';
  }

  @override
  String get searchConfirmBody => 'Ask for their name.';

  @override
  String get searchUsed =>
      'There’s already a ticket for this invitation. Search for the name again.';

  @override
  String get searchEnded =>
      'This invitation no longer works. Ask the promoter.';

  @override
  String get searchPaused =>
      'No guests are let in right now. Ask the promoter.';

  @override
  String get searchWasIn => 'already let in';

  @override
  String searchWasInAt(String time) {
    return 'let in at $time';
  }

  @override
  String get searchAtExit => 'Search only lets in, even while you’re on “Out”.';

  @override
  String get searchPassesOnly => 'Only passes count here.';

  @override
  String searchNameLetInLabel(String name) {
    return 'Let $name in';
  }

  @override
  String get scannerTypeCode => 'Type code';

  @override
  String get searchOfflineCode => 'Without signal only a code works.';

  @override
  String get searchWhereBefore => 'not in yet';

  @override
  String get searchWhereIn => 'inside';

  @override
  String get searchWhereOut => 'outside';

  @override
  String get searchLetOut => 'Let out';

  @override
  String searchLetOutLabel(String name, int number) {
    return 'Let $name out, ticket $number';
  }

  @override
  String searchConfirmOutTitle(String name) {
    return 'Let $name out?';
  }

  @override
  String get noteTypedNotKept =>
      'Not saved. Type the code again once there’s signal.';

  @override
  String get noteTypedAgain => 'Not saved. Type the code again.';

  @override
  String get chipTie => 'Link chip';

  @override
  String chipTieLabel(String name) {
    return '$name: Link chip';
  }

  @override
  String get chipHold => 'Hold the chip to your phone.';

  @override
  String get chipReplaces => 'The old chip will stop working.';

  @override
  String get chipTying => 'Linking.';

  @override
  String get chipTied => 'Chip linked.';

  @override
  String get chipTiedHint =>
      'It now works like the ticket. Phones without signal don’t know it yet.';

  @override
  String get chipUndo => 'Undo';

  @override
  String get chipUndone => 'Undone. The ticket now has no chip.';

  @override
  String get chipDone => 'Done';

  @override
  String get chipNotFit => 'This chip doesn’t work here. Use another one.';

  @override
  String get chipTaken =>
      'This chip already belongs to another ticket. Use another one.';

  @override
  String get chipTicketOut =>
      'This ticket can’t take a chip any more. Scan it again.';

  @override
  String get chipNotIn =>
      'Let them in first, then link the chip. Scan the ticket again.';

  @override
  String get chipNoNetwork =>
      'You can’t link a chip without signal. Just keep scanning.';

  @override
  String get chipNoAnswer =>
      'Kadenz isn’t answering. Hold the chip to your phone again.';

  @override
  String get chipFailed =>
      'That didn’t work. The ticket works without a chip too.';

  @override
  String get chipRead => 'Chip read. Check the app.';

  @override
  String get chipScan => 'Read chip';

  @override
  String get detailChipUnknown => 'This chip isn’t linked to a ticket.';

  @override
  String detailChipNotInList(String time) {
    return 'Maybe linked after $time.';
  }

  @override
  String get sayShowTicket => '“Can I see your ticket, please?”';

  @override
  String get noteScanTicket => 'Scan the ticket.';

  @override
  String get noteOrByName => 'Or search for the name.';

  @override
  String get noteChipNotInList =>
      'Scan the ticket. With signal the app loads a new ticket list.';

  @override
  String get chipEnd => 'Remove chip';

  @override
  String chipEndLabel(String name, int number) {
    return '$name, ticket $number: Remove chip';
  }

  @override
  String chipEndTitle(String name) {
    return 'Remove $name’s chip?';
  }

  @override
  String get chipEndBody => 'The ticket stays valid. The chip doesn’t.';

  @override
  String get chipEnded => 'Chip removed.';

  @override
  String get moreChips => 'Chips';

  @override
  String get moreChipsReady => 'This phone reads chips.';

  @override
  String get moreChipsOff =>
      'NFC is off. Turn it on in your phone’s settings to read chips.';

  @override
  String get moreChipsNone => 'This phone can’t read chips.';

  @override
  String get doublesTicketPlain => 'One ticket';

  @override
  String get chipTakenAsk =>
      'This chip belongs to another ticket. Remove it there and link it here?';

  @override
  String get chipMove => 'Link it here';

  @override
  String get chipOther => 'Use another chip';

  @override
  String get chipEndAsk => 'Remove this chip?';

  @override
  String get chipEndedHint =>
      'Phones without signal still accept it until they have signal again.';

  @override
  String get reasonChipEnded => 'Chip was no longer valid';

  @override
  String get chipNotShown => 'Scan the ticket and tap “Link chip”.';

  @override
  String get resultSameAgain => 'The same ticket again';
}
