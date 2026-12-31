// One outcome of every kind, with what must be on screen for it.
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';

final DateTime _listAt = DateTime(2027, 1, 16, 19, 42);

const PassInfo _crew = PassInfo(
  kind: 'crew',
  name: 'Kim Sander',
  act: 'Pflasterkrawall',
  areas: ['backstage'],
);

final List<(String, Outcome, List<String>, List<String>)> outcomes = [
  (
    'yes',
    const Outcome(Verdict.yes, holderName: 'Jule Brandt', number: 2),
    ['JA', 'Jule Brandt', '1 Person', 'Ticket 2'],
    ['YES', 'Jule Brandt', '1 person', 'Ticket 2'],
  ),
  (
    'yes for a guest',
    const Outcome(
      Verdict.yes,
      holderName: 'Łucja Śliwa',
      number: 1,
      guestOf: 'Die Vorband',
    ),
    ['JA', 'Łucja Śliwa', 'Gast von Die Vorband'],
    ['YES', 'Łucja Śliwa', 'Guest of Die Vorband'],
  ),
  (
    'yes from the list',
    Outcome(Verdict.yes, listAt: _listAt),
    ['JA', '1 Person', 'Ohne Netz geprüft, Stand 19:42 Uhr. Darum kein Name.'],
    [
      'YES',
      '1 person',
      'Checked without signal, as of 19:42. That’s why there’s no name.',
    ],
  ),
  (
    'already in',
    Outcome(
      Verdict.alreadyIn,
      holderName: 'Mirko Tarnow',
      number: 1,
      since: DateTime(2027, 1, 16, 20, 41),
    ),
    [
      'SCHON',
      'DRIN',
      'Seit 20:41 Uhr',
      'Mirko Tarnow, Ticket 1',
      'Stempel auf der Hand? Dann rein.',
    ],
    [
      'ALREADY',
      'IN',
      'Since 20:41',
      'Mirko Tarnow, ticket 1',
      'Stamp on the hand? Let them in.',
    ],
  ),
  (
    'other event',
    const Outcome(Verdict.otherEvent),
    ['FALSCHES', 'EVENT', 'Das Ticket gilt nicht für Pflasterkrawall.'],
    ['WRONG', 'EVENT', 'This ticket isn’t for Pflasterkrawall.'],
  ),
  (
    'other day',
    Outcome(
      Verdict.otherDay,
      eventTitle: 'Lautes Wochenende',
      eventStartsAt: DateTime(2027, 2, 5, 18),
    ),
    [
      'FALSCHER',
      'TAG',
      'Lautes Wochenende beginnt am Freitag, 5.\u00a0Februar.',
      '„Dein Ticket ist erst für Freitag, 5.\u00a0Februar. '
          'Heute leider noch nicht.“',
    ],
    [
      'WRONG',
      'DAY',
      'Lautes Wochenende starts on Friday 5\u00a0February.',
      '“Sorry, your ticket is for Friday 5\u00a0February, not for today.”',
    ],
  ),
  (
    'a day that has passed',
    Outcome(Verdict.otherDay, eventStartsAt: DateTime(2027, 1, 10)),
    ['Pflasterkrawall ist an einem anderen Tag.'],
    ['Pflasterkrawall is on another day.'],
  ),
  (
    'not valid',
    const Outcome(Verdict.notValid, reason: Reason.withdrawn),
    [
      'UNGÜLTIG',
      'Dieses Ticket gibt es nicht mehr.',
      '„Das Ticket gilt leider nicht. Schau bitte mal in Deine Mails.“',
    ],
    ['NOT', 'VALID', 'This ticket no longer exists.'],
  ),
  (
    'cancelled',
    const Outcome(Verdict.notValid, reason: Reason.cancelled),
    [
      'Das Event ist abgesagt.',
      '„Das Event ist leider abgesagt. Schau bitte in Deine Mails.“',
    ],
    [
      'The event is cancelled.',
      '“Sorry, the event is cancelled. Please check your email.”',
    ],
  ),
  (
    'old code',
    const Outcome(Verdict.notValid, reason: Reason.outdatedCode),
    [
      'Es gibt einen neueren Code.',
      '„Das ist ein alter Code. Hast Du eine neuere Mail?“',
    ],
    [
      'There’s a newer code.',
      '“This is an old code. Do you have a newer email?”',
    ],
  ),
  (
    'stopped event',
    const Outcome(Verdict.notValid, reason: Reason.held),
    [
      'Für dieses Event gibt es gerade keinen Einlass. '
          'Frag bei den Veranstaltern.',
      '„Gerade darf ich niemanden reinlassen. Ich frag kurz nach.“',
    ],
    [
      'There’s no entry for this event right now. Ask the promoter.',
      '“I can’t let anyone in right now. I’ll quickly ask.”',
    ],
  ),
  (
    'no ticket',
    const Outcome(Verdict.noTicket),
    ['KEIN', 'TICKET', 'Der Code ist nicht von Kadenz.'],
    ['NO', 'TICKET', 'This code isn’t from Kadenz.'],
  ),
  (
    'retrying',
    const Outcome(Verdict.notChecked, reason: Reason.serverSilent),
    [
      'NICHT',
      'GEPRÜFT',
      'Kadenz antwortet gerade nicht.',
      '„Moment bitte, halt das Ticket noch kurz hin.“',
      'Die App versucht es von allein weiter.',
    ],
    [
      'NOT',
      'CHECKED',
      'Kadenz isn’t answering right now.',
      'The app keeps trying by itself.',
    ],
  ),
  (
    'no list',
    const Outcome(Verdict.notChecked, reason: Reason.noList),
    [
      'Kein Netz, keine Ticketliste.',
      'Frag bei den Veranstaltern. Sobald Netz da ist, scann noch mal.',
    ],
    [
      'No signal, no ticket list.',
      'Ask the promoter. Scan again once there’s signal.',
    ],
  ),
  (
    'an unknown answer',
    const Outcome(Verdict.notChecked, reason: Reason.unknownAnswer),
    [
      'Die App versteht die Antwort nicht.',
      'Noch nicht einlassen. Scann noch mal.',
    ],
    [
      'The app doesn’t understand the answer.',
      'Don’t let them in yet. Scan again.',
    ],
  ),
  (
    'not in the list',
    Outcome(Verdict.notInList, listAt: _listAt),
    [
      'NICHT',
      'GEFUNDEN',
      'Vielleicht erst nach 19:42 Uhr gebucht.',
      'Frag bei den Veranstaltern. Sobald Netz da ist, scann noch mal.',
    ],
    [
      'NOT',
      'FOUND',
      'Maybe booked after 19:42.',
      'Ask the promoter. Scan again once there’s signal.',
    ],
  ),
  (
    'back again',
    const Outcome(Verdict.yes, reason: Reason.back, holderName: 'Jule Brandt'),
    ['JA', 'Jule Brandt', 'Wieder da'],
    ['YES', 'Jule Brandt', 'Back again'],
  ),
  (
    'went out',
    const Outcome(Verdict.wentOut, holderName: 'Jule Brandt', number: 2),
    ['RAUS', 'Jule Brandt, Ticket 2', '„Bis gleich!“'],
    ['OUT', 'Jule Brandt, ticket 2', '“See you in a bit.”'],
  ),
  (
    'inside, and coming out',
    Outcome(
      Verdict.alreadyIn,
      since: DateTime(2027, 1, 16, 20, 41),
      reentry: Reentry.scan,
      action: AnswerAction.goesOut,
    ),
    ['SCHON', 'DRIN', 'Seit 20:41 Uhr', 'Kommt von drinnen, geht raus'],
    ['ALREADY', 'IN', 'Since 20:41', 'Coming from inside, going out'],
  ),
  (
    'only just out',
    Outcome(
      Verdict.justLeft,
      since: DateTime(2027, 1, 16, 20, 43),
      action: AnswerAction.comeInAnyway,
    ),
    [
      'GERADE',
      'ERST RAUS',
      'Seit 20:43 Uhr',
      '„Warst Du das gerade?“',
      'Doch rein',
    ],
    ['ONLY JUST', 'OUT', '“Was that you just now?”', 'Let in anyway'],
  ),
  (
    'already out',
    const Outcome(Verdict.alreadyOut),
    ['SCHON', 'DRAUSSEN', 'Mit dem Ticket ist schon jemand draußen.'],
    ['ALREADY', 'OUT', 'Someone is already out on this ticket.'],
  ),
  (
    'not in yet',
    const Outcome(Verdict.notInYet),
    ['WAR NOCH', 'NICHT DRIN', 'Mit dem Ticket war noch niemand drin.'],
    ['NOT IN', 'YET', 'Nobody has been in on this ticket yet.'],
  ),
  (
    'no way back in',
    Outcome(
      Verdict.noReentry,
      reentry: Reentry.none,
      stampBefore: DateTime(2027, 1, 16, 21, 40),
    ),
    [
      'NICHT',
      'WIEDER REIN',
      'Heute kommt niemand wieder rein.',
      'Stempel von vor 21:40 gilt.',
    ],
    [
      'NO WAY',
      'BACK IN',
      'Nobody comes back in tonight.',
      'A stamp from before 21:40 counts.',
    ],
  ),
  (
    'no scan out',
    const Outcome(Verdict.noExit, reentry: Reentry.stamp),
    ['KEIN', 'RAUS-SCAN', 'Gib einen Stempel auf die Hand.'],
    ['NO SCAN', 'OUT', 'Stamp their hand.'],
  ),
  (
    'yes to a pass',
    const Outcome(Verdict.yes, pass: _crew, place: Place.backstage),
    [
      'JA',
      'Crew',
      'Kim Sander',
      'Pflasterkrawall',
      'Einlass',
      'Backstage',
      'Fotograben',
    ],
    ['YES', 'Crew', 'Kim Sander', 'Door', 'Backstage', 'Photo pit'],
  ),
  (
    'yes to a pass from the list',
    Outcome(
      Verdict.yes,
      pass: const PassInfo(kind: 'press', areas: ['pit']),
      listAt: _listAt,
    ),
    [
      'JA',
      'Presse',
      'Einlass',
      'Backstage',
      'Fotograben',
      'Ohne Netz geprüft, Stand 19:42 Uhr. Darum kein Name.',
    ],
    ['YES', 'Press', 'Door', 'Backstage', 'Photo pit'],
  ),
  (
    'front only',
    const Outcome(
      Verdict.frontOnly,
      place: Place.pit,
      pass: PassInfo(kind: 'act', name: 'Jule Brandt', companion: true),
    ),
    [
      'NUR',
      'VORN',
      'Begleitung von Jule Brandt',
      'Der Pass gilt nicht für den Fotograben.',
      '„Hier kommst Du damit nicht durch. Vorn schon.“',
    ],
    [
      'FRONT',
      'ONLY',
      'Companion of Jule Brandt',
      'This pass isn’t valid for the photo pit.',
    ],
  ),
  (
    'pass not yet',
    Outcome(
      Verdict.passNotYet,
      pass: PassInfo(name: 'Kim Sander', validFrom: DateTime(2027, 1, 22, 6)),
    ),
    [
      'NOCH',
      'NICHT',
      'Kim Sander',
      'Der Pass gilt ab Freitag, 6 Uhr.',
      '„Du bist zu früh. Ab Freitag, 6 Uhr geht’s.“',
    ],
    ['NOT', 'YET', 'The pass is valid from Friday, 06:00.'],
  ),
  (
    'pass over',
    Outcome(
      Verdict.passOver,
      pass: PassInfo(validUntil: DateTime(2027, 1, 16, 12)),
    ),
    ['VORBEI', 'Der Pass galt bis Samstag, 12 Uhr.'],
    ['OVER', 'The pass was valid until Saturday, 12:00.'],
  ),
  (
    'pass ended',
    const Outcome(
      Verdict.notValid,
      reason: Reason.passEnded,
      pass: PassInfo(),
    ),
    [
      'UNGÜLTIG',
      'Dieser Pass gilt nicht mehr.',
      'Kein neuer Link? Such den Namen auf der Liste.',
    ],
    ['NOT', 'VALID', 'This pass no longer works.'],
  ),
  (
    'pass of another event',
    const Outcome(Verdict.otherEvent, pass: PassInfo()),
    ['Der Pass gilt nicht für Pflasterkrawall.'],
    ['This pass isn’t for Pflasterkrawall.'],
  ),
  (
    'passes only',
    const Outcome(Verdict.passOnly, place: Place.backstage, pass: PassInfo()),
    [
      'NUR MIT',
      'PASS',
      'Das ist ein Ticket. Es bleibt gültig.',
      '„Mit dem Ticket bitte vorn rein.“',
    ],
    ['PASSES', 'ONLY', 'This is a ticket. It stays valid.'],
  ),
  (
    'app too old',
    const Outcome(Verdict.notChecked, reason: Reason.appTooOld),
    ['Diese App ist zu alt dafür. Hol Dir das Update.'],
    ['This app is too old for it. Get the update.'],
  ),
];
