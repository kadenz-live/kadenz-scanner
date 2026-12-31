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
    [
      'JA',
      '1 Person',
      'Mit der Liste von 19:42 Uhr geprüft. Darin stehen keine Namen.',
    ],
    ['YES', '1 person', 'Checked with the list from 19:42. It holds no names.'],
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
    ['ANDERES', 'EVENT', 'Das Ticket gilt nicht für Pflasterkrawall.'],
    ['OTHER', 'EVENT', 'This ticket isn’t for Pflasterkrawall.'],
  ),
  (
    'other day',
    Outcome(
      Verdict.otherDay,
      eventTitle: 'Lautes Wochenende',
      eventStartsAt: DateTime(2027, 2, 5, 18),
    ),
    [
      'ANDERER',
      'TAG',
      'Lautes Wochenende ist ab Freitag, 5.\u00a0Februar.',
      '„Dein Ticket ist erst für Freitag. Heute kommst Du damit nicht rein.“',
    ],
    [
      'OTHER',
      'DAY',
      'Lautes Wochenende starts on Friday 5\u00a0February.',
      '“Your ticket is for Friday. It won’t get you in today.”',
    ],
  ),
  (
    'a day that has passed',
    Outcome(Verdict.otherDay, eventStartsAt: DateTime(2027, 1, 10)),
    ['Pflasterkrawall ist nicht heute.'],
    ['Pflasterkrawall isn’t today.'],
  ),
  (
    'not valid',
    const Outcome(Verdict.notValid, reason: Reason.withdrawn),
    ['NICHT', 'GÜLTIG', 'Zurückgegeben oder beendet.'],
    ['NOT', 'VALID', 'Returned or ended.'],
  ),
  (
    'cancelled',
    const Outcome(Verdict.notValid, reason: Reason.cancelled),
    ['Das Event ist abgesagt.'],
    ['The event is cancelled.'],
  ),
  (
    'no ticket',
    const Outcome(Verdict.noTicket),
    ['KEIN', 'TICKET', 'Der Code ist nicht von Kadenz.'],
    ['NOT A', 'TICKET', 'This code isn’t from Kadenz.'],
  ),
  (
    'retrying',
    const Outcome(Verdict.notChecked, reason: Reason.serverSilent),
    [
      'NICHT',
      'GEPRÜFT',
      'Kadenz antwortet gerade nicht.',
      '„Moment, lass das Handy bitte noch kurz da.“',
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
    ['Kein Netz, und auf diesem Handy ist noch keine Liste.', 'Scan noch mal.'],
    ['No network, and there’s no list on this phone yet.', 'Scan it again.'],
  ),
  (
    'not allowed',
    const Outcome(Verdict.notChecked, reason: Reason.notAllowed),
    ['Du bist für dieses Event nicht für den Einlass eingetragen.'],
    ['You aren’t down for the door at this event.'],
  ),
  (
    'an unknown answer',
    const Outcome(
      Verdict.notChecked,
      reason: Reason.unknownAnswer,
      message: 'Ticket ist gerade draußen.',
    ),
    ['Ticket ist gerade draußen.', 'Noch nicht einlassen.'],
    ['Ticket ist gerade draußen.', 'Don’t let them in yet.'],
  ),
  (
    'not in the list',
    Outcome(Verdict.notInList, listAt: _listAt),
    [
      'NICHT IN',
      'DER LISTE',
      'Vielleicht erst nach 19:42 Uhr gebucht.',
      'Mit Netz noch mal scannen.',
    ],
    [
      'NOT ON',
      'THE LIST',
      'Maybe booked after 19:42.',
      'Scan again once there’s a network.',
    ],
  ),
];
