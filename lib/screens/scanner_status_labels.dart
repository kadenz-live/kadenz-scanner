import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../scanning/verdict.dart';
import '../theme/brand.dart';
import '../widgets/symbols.dart';

/// The word, colours and symbol of each answer. The one place that maps a
/// verdict to what is shown.
extension VerdictLook on Verdict {
  /// Large words; a line break separates the two lines of the design.
  String words(AppLocalizations l) => switch (this) {
    Verdict.yes => l.verdictYes,
    Verdict.alreadyIn => l.verdictAlreadyIn,
    Verdict.otherEvent => l.verdictOtherEvent,
    Verdict.otherDay => l.verdictOtherDay,
    Verdict.notValid => l.verdictNotValid,
    Verdict.noTicket => l.verdictNoTicket,
    Verdict.notChecked => l.verdictNotChecked,
    Verdict.notInList => l.verdictNotInList,
  };

  /// The same words on one line, for lists.
  String label(AppLocalizations l) => words(l).replaceAll('\n', ' ');

  Color get ground => switch (tone) {
    Tone.yes => KadenzBrand.yesGround,
    Tone.already => KadenzBrand.alreadyGround,
    Tone.no => KadenzBrand.noGround,
    Tone.open => KadenzBrand.openGround,
  };

  Color get ink => switch (tone) {
    Tone.yes => KadenzBrand.yesText,
    Tone.already => KadenzBrand.alreadyText,
    Tone.no => KadenzBrand.noText,
    Tone.open => KadenzBrand.openText,
  };

  Symbol get symbol => switch (tone) {
    Tone.yes => Symbol.check,
    Tone.already => Symbol.clock,
    Tone.no => Symbol.cross,
    Tone.open => Symbol.question,
  };
}

/// The lines below the large word.
class OutcomeText {
  const OutcomeText({this.detail, this.say, this.note});

  /// What is the matter.
  final String? detail;

  /// The sentence to say to the guest, in quotation marks.
  final String? say;

  /// What happens next.
  final String? note;

  factory OutcomeText.of(
    AppLocalizations l,
    Outcome o, {
    required String eventTitle,
    required DateTime now,
    bool retrying = false,
  }) {
    final locale = l.localeName;
    final listTime = o.listAt == null ? null : clockTime(o.listAt!, locale);
    final name = o.holderName;
    final number = o.number;

    switch (o.verdict) {
      case Verdict.yes:
        return OutcomeText(
          note: listTime == null ? null : l.noteCheckedWithList(listTime),
        );
      case Verdict.alreadyIn:
        return OutcomeText(
          detail: name == null
              ? null
              : number == null
              ? name
              : l.resultHolderTicket(name, number),
          say: l.sayAlreadyIn,
          // A stamp on the hand is as good as a scan.
          note: l.noteStamp,
        );
      case Verdict.otherEvent:
        return OutcomeText(
          detail: l.detailOtherEvent(eventTitle),
          say: l.sayOtherEvent,
        );
      case Verdict.otherDay:
        final title = o.eventTitle ?? eventTitle;
        final starts = o.eventStartsAt?.toLocal();
        if (starts == null || !starts.isAfter(now)) {
          return OutcomeText(
            detail: l.detailOtherDay(title),
            say: l.sayOtherDay,
          );
        }
        return OutcomeText(
          detail: l.detailOtherDayFrom(
            title,
            DateFormat(l.dateLong, locale).format(starts),
          ),
          say: l.sayOtherDayFrom(DateFormat(l.dateLong, locale).format(starts)),
        );
      case Verdict.notValid:
        return OutcomeText(
          detail: switch (o.reason) {
            Reason.cancelled => l.detailCancelled,
            Reason.held => l.detailHeld,
            Reason.over => l.detailOver,
            Reason.outdatedCode => l.detailOutdatedCode,
            Reason.listInvalid => l.detailListInvalid,
            _ => l.detailWithdrawn,
          },
          say: switch (o.reason) {
            Reason.outdatedCode => l.sayOldCode,
            Reason.cancelled => l.sayCancelled,
            Reason.held => l.sayBlocked,
            _ => l.sayNotValid,
          },
        );
      case Verdict.noTicket:
        return OutcomeText(
          detail: o.reason == Reason.typedUnknown
              ? l.detailTypedUnknown
              : l.detailNoTicket,
          say: l.sayNoTicket,
        );
      case Verdict.notInList:
        return OutcomeText(
          detail: listTime == null ? null : l.detailNotInList(listTime),
          say: l.sayNotInList,
          note: l.noteScanWithNetwork,
        );
      case Verdict.notChecked:
        // An answer this build does not know: a plain, neutral no. Nothing is
        // assumed about the guest.
        if (o.reason == Reason.unknownAnswer) {
          return OutcomeText(detail: l.detailUnknownAnswer, note: l.noteNotYet);
        }
        final detail = switch (o.reason) {
          Reason.noList => l.detailNoList,
          Reason.listTooOld => l.detailListTooOld,
          Reason.eventGone => l.detailEventGone,
          Reason.codeNeedsNetwork => l.detailCodeNeedsNetwork,
          _ => l.detailServerSilent,
        };
        // Where asking again cannot help, nobody is asked to wait.
        final waits =
            o.reason != Reason.eventGone && o.reason != Reason.codeNeedsNetwork;
        // Without a list, scanning again helps only once there is a network.
        final withoutList =
            o.reason == Reason.noList || o.reason == Reason.listTooOld;
        final next = retrying
            ? l.noteRetrying
            : withoutList
            ? l.noteScanWithNetwork
            : l.noteScanAgain;
        return OutcomeText(
          detail: detail,
          say: waits ? l.sayNotChecked : null,
          note: waits ? next : null,
        );
    }
  }
}

/// `20:41`, in the phone's time zone.
String clockTime(DateTime at, String locale) =>
    DateFormat.Hm(locale).format(at.toLocal());
