// One outcome of every kind, with what must be on screen for it.
import 'package:kadenz_scanner/scanning/verdict.dart';

final DateTime _listAt = DateTime(2027, 1, 16, 19, 42);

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
];
