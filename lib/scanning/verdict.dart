import 'package:flutter/foundation.dart';

/// The four families of answers: one colour, one sound, one vibration each.
enum Tone { yes, already, no, open }

/// What the door sees. The answer screen draws any of these from its word,
/// colour and symbol, so a further answer is one more value here.
enum Verdict {
  yes(Tone.yes),
  alreadyIn(Tone.already),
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
  withdrawn,
  cancelled,
  held,
  over,
  outdatedCode,
  listInvalid,
  typedUnknown,
  serverSilent,
  noList,
  listTooOld,
  notAllowed,
  unknownAnswer,
  eventGone,
  codeNeedsNetwork,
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
    this.message,
  });

  final Verdict verdict;
  final Reason reason;
  final String? holderName;
  final int? number;
  final String? ticketType;
  final String? guestOf;

  /// When the holder went in.
  final DateTime? since;

  /// The event the ticket is for, where the server names it.
  final String? eventTitle;
  final DateTime? eventStartsAt;

  /// Set when the list on this phone answered: the time the list was made.
  final DateTime? listAt;

  /// The server's own words, kept for answers this build does not know.
  final String? message;

  bool get fromList => listAt != null;
}
