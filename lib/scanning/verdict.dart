import 'package:flutter/foundation.dart';

import '../models/door_way.dart';

/// The four families of answers: one colour, one sound, one vibration each.
enum Tone { yes, already, no, open }

/// What the door sees. The answer screen draws any of these from its word,
/// colour and symbol, so a further answer is one more value here.
enum Verdict {
  yes(Tone.yes),

  /// Scanned out: a good answer, and never to be read as a way in.
  wentOut(Tone.yes),

  alreadyIn(Tone.already),

  /// Out for a moment only, at the entrance again.
  justLeft(Tone.already),
  alreadyOut(Tone.already),
  notInYet(Tone.already),

  /// Went out on an evening on which nobody comes back in.
  noReentry(Tone.no),

  /// Nobody is scanned out here.
  noExit(Tone.open),

  /// A pass that is for the front only.
  frontOnly(Tone.no),
  passNotYet(Tone.no),
  passOver(Tone.no),

  /// A ticket where only passes count.
  passOnly(Tone.no),

  otherEvent(Tone.no),
  otherDay(Tone.no),
  notValid(Tone.no),
  noTicket(Tone.no),

  /// No verdict on the guest: nothing could be asked.
  notChecked(Tone.open),

  /// No verdict on the guest: the list on this phone may be older than the
  /// ticket.
  notInList(Tone.open);

  const Verdict(this.tone);
  final Tone tone;
}

/// Why, where one verdict has several causes.
enum Reason {
  none,

  /// A yes for somebody who had gone out.
  back,
  withdrawn,
  cancelled,
  held,
  over,
  outdatedCode,
  listInvalid,
  passEnded,
  typedUnknown,

  /// A chip that stands for no ticket here, or does so no more.
  chipUnknown,
  serverSilent,
  noList,
  listTooOld,
  unknownAnswer,
  eventGone,
  codeNeedsNetwork,

  /// Somebody found by name cannot be checked without a network.
  nameNeedsNetwork,

  /// The server does not know the way or the place the app sent.
  appTooOld,

  /// The scan's id belongs to another scan: a new one is needed.
  scanAgain,
}

/// The one thing that can be tapped on an answer.
enum AnswerAction {
  /// Somebody who is inside goes out.
  goesOut,

  /// Let in although the way out was only moments ago.
  comeInAnyway,
}

/// What an answer about a pass shows. Name, act and outlet only come from the
/// server, for who may read the names at the door.
@immutable
class PassInfo {
  const PassInfo({
    this.kind = '',
    this.name,
    this.act,
    this.outlet,
    this.companion = false,
    this.areas = const [],
    this.validFrom,
    this.validUntil,
  });

  /// `act`, `crew`, `helper` or `press`.
  final String kind;
  final String? name;
  final String? act;
  final String? outlet;
  final bool companion;

  /// Where it is good beside the door.
  final List<String> areas;
  final DateTime? validFrom;
  final DateTime? validUntil;

  bool goodFor(Place place) =>
      place == Place.door || areas.contains(place.name);
}

/// One answer with what the screen shows beside it.
@immutable
class Outcome {
  const Outcome(
    this.verdict, {
    this.reason = Reason.none,
    this.holderName,
    this.number,
    this.ticketType,
    this.guestOf,
    this.since,
    this.eventTitle,
    this.eventStartsAt,
    this.listAt,
    this.action,
    this.pass,
    this.place = Place.door,
    this.reentry,
    this.stampBefore,
    this.notKept = false,
    this.ticketId,
    this.orByName = false,
  });

  final Verdict verdict;
  final Reason reason;
  final String? holderName;
  final int? number;
  final String? ticketType;
  final String? guestOf;

  /// When the holder went in, or out.
  final DateTime? since;

  /// The event the ticket is for, where the server names it.
  final String? eventTitle;
  final DateTime? eventStartsAt;

  /// Set when the list on this phone answered: the time the list was made.
  final DateTime? listAt;

  final AnswerAction? action;

  /// Set when the answer is about a pass.
  final PassInfo? pass;

  /// Where the phone stood.
  final Place place;

  /// How one gets back in, where the event has a way out.
  final Reentry? reentry;

  /// A stamp given before this moment still counts.
  final DateTime? stampBefore;

  /// A typed code that could not be checked: nothing is kept to send later.
  final bool notKept;

  /// The free or guest ticket it is about: only to these can a chip be tied.
  final String? ticketId;

  /// The account may search for a name: the other way without a ticket.
  final bool orByName;

  bool get fromList => listAt != null;
}
