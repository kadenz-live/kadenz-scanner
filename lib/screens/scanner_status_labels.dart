import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/door_way.dart';
import '../scanning/verdict.dart';
import '../theme/brand.dart';
import '../widgets/symbols.dart';

/// The word, colours and symbol of each answer. The one place that maps a
/// verdict to what is shown.
extension VerdictLook on Verdict {
  /// Large words; a line break separates the two lines of the design.
  String words(AppLocalizations l) => switch (this) {
    Verdict.yes => l.verdictYes,
    Verdict.wentOut => l.verdictWentOut,
    Verdict.alreadyIn => l.verdictAlreadyIn,
    Verdict.justLeft => l.verdictJustLeft,
    Verdict.alreadyOut => l.verdictAlreadyOut,
    Verdict.notInYet => l.verdictNotInYet,
    Verdict.noReentry => l.verdictNoReentry,
    Verdict.noExit => l.verdictNoExit,
    Verdict.frontOnly => l.verdictFrontOnly,
    Verdict.passNotYet => l.verdictNotYet,
    Verdict.passOver => l.verdictOver,
    Verdict.passOnly => l.verdictPassOnly,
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

  Symbol get symbol => switch (this) {
    // Never to be read as a way in.
    Verdict.wentOut => Symbol.leave,
    _ => switch (tone) {
      Tone.yes => Symbol.check,
      Tone.already => Symbol.clock,
      Tone.no => Symbol.cross,
      Tone.open => Symbol.question,
    },
  };
}

/// Where the phone stands, and the icon of it.
extension PlaceLook on Place {
  String label(AppLocalizations l) => switch (this) {
    Place.door => l.placeDoor,
    Place.backstage => l.placeBackstage,
    Place.pit => l.placePit,
  };

  Symbol get symbol => switch (this) {
    Place.door => Symbol.door,
    Place.backstage => Symbol.curtain,
    Place.pit => Symbol.camera,
  };
}

extension PassLook on PassInfo {
  /// The large word under the yes.
  String kindWord(AppLocalizations l) {
    if (companion) return l.passCompanion;
    return switch (kind) {
      'act' => l.passKindAct,
      'crew' || 'helper' => l.passKindCrew,
      'press' => l.passKindPress,
      _ => l.searchPass,
    };
  }

  /// Null for who may not read names at the door: then nothing stands here.
  String? nameLine(AppLocalizations l) {
    final name = this.name;
    if (name == null || name.isEmpty) return null;
    return companion ? l.passCompanionOf(name) : name;
  }

  String? get from {
    for (final value in [act, outlet]) {
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  /// The three places in words, for a screen reader.
  List<String> placesSpoken(AppLocalizations l) {
    String list(Iterable<Place> places) {
      final names = [for (final place in places) place.label(l)];
      if (names.length < 2) return names.join();
      return l.listAnd(
        names.sublist(0, names.length - 1).join(', '),
        names.last,
      );
    }

    final good = Place.values.where(goodFor);
    final not = Place.values.where((place) => !goodFor(place));
    return [
      l.passGoodFor(list(good)),
      if (not.isNotEmpty) l.passNotFor(list(not)),
    ];
  }
}

/// The lines below the large word.
class OutcomeText {
  const OutcomeText({this.name, this.detail, this.say, this.note});

  /// Whom it is about, where a pass says so.
  final String? name;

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
    final holder = name == null
        ? null
        : number == null
        ? name
        : l.resultHolderTicket(name, number);
    final passName = o.pass?.nameLine(l);
    final stamp = o.stampBefore == null
        ? null
        : l.noteStampUntil(clockTime(o.stampBefore!, locale));
    String when(DateTime? at) => at == null ? '' : passTime(l, at, now);

    switch (o.verdict) {
      case Verdict.yes:
        return OutcomeText(
          note: listTime == null
              ? null
              : o.pass != null
              ? l.notePassFromList(listTime)
              : l.noteCheckedWithList(listTime),
        );
      case Verdict.wentOut:
        return OutcomeText(
          detail: holder,
          say: l.sayBye,
          note: listTime == null ? null : l.noteCheckedWithList(listTime),
        );
      case Verdict.alreadyIn:
        return OutcomeText(
          detail: holder,
          say: l.sayAlreadyIn,
          note:
              stamp ??
              switch (o.reentry) {
                // A stamp on the hand is as good as a scan.
                null || Reentry.stamp => l.noteStamp,
                Reentry.none => l.noteNoReentry,
                // Coming from inside is the button.
                Reentry.scan => null,
              },
        );
      case Verdict.justLeft:
        return OutcomeText(detail: l.detailJustLeft, say: l.sayJustLeft);
      case Verdict.alreadyOut:
        return OutcomeText(detail: l.detailAlreadyOut);
      case Verdict.notInYet:
        return OutcomeText(detail: l.detailNotInYet);
      case Verdict.noReentry:
        return OutcomeText(
          detail: l.noteNoReentry,
          say: l.sayNoReentry,
          note: stamp,
        );
      case Verdict.noExit:
        return OutcomeText(
          detail: switch (o.reentry) {
            Reentry.stamp => l.detailNoExitStamp,
            Reentry.none => l.detailNoExitNone,
            null || Reentry.scan => l.detailNoExitTicket,
          },
          note: o.reentry == Reentry.stamp ? l.noteStampOut : null,
        );
      case Verdict.frontOnly:
        return OutcomeText(
          name: passName,
          detail: o.place == Place.pit
              ? l.detailFrontOnlyPit
              : l.detailFrontOnlyBackstage,
          say: l.sayFrontOnly,
        );
      case Verdict.passNotYet:
        final from = when(o.pass?.validFrom);
        return OutcomeText(
          name: passName,
          detail: l.detailNotYet(from),
          say: l.sayNotYet(from),
        );
      case Verdict.passOver:
        return OutcomeText(
          name: passName,
          detail: l.detailPassOver(when(o.pass?.validUntil)),
          say: l.sayPassOver,
        );
      case Verdict.passOnly:
        return OutcomeText(detail: l.detailPassOnly, say: l.sayPassOnly);
      case Verdict.otherEvent:
        if (o.pass != null) {
          return OutcomeText(
            detail: l.detailPassOtherEvent(eventTitle),
            say: l.sayPassOtherEvent,
          );
        }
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
        if (o.reason == Reason.passEnded) {
          return OutcomeText(
            detail: l.detailPassEnded,
            say: l.sayPassEnded,
            note: l.notePassEnded,
          );
        }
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
      case Verdict.noTicket when o.reason == Reason.chipUnknown:
        return OutcomeText(
          detail: l.detailChipUnknown,
          say: l.sayShowTicket,
          note: [l.noteScanTicket, if (o.orByName) l.noteOrByName].join(' '),
        );
      case Verdict.noTicket:
        return OutcomeText(
          detail: o.reason == Reason.typedUnknown
              ? l.detailTypedUnknown
              : l.detailNoTicket,
          say: l.sayNoTicket,
        );
      case Verdict.notInList when o.reason == Reason.chipUnknown:
        return OutcomeText(
          detail: listTime == null ? null : l.detailChipNotInList(listTime),
          say: l.sayShowTicket,
          note: l.noteChipNotInList,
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
        if (o.reason == Reason.appTooOld) {
          return OutcomeText(detail: l.detailAppTooOld);
        }
        if (o.reason == Reason.scanAgain) {
          return OutcomeText(detail: l.detailScanAgain, note: l.noteScanAgain);
        }
        final detail = switch (o.reason) {
          Reason.noList => l.detailNoList,
          Reason.listTooOld => l.detailListTooOld,
          Reason.eventGone => l.detailEventGone,
          Reason.codeNeedsNetwork => l.detailCodeNeedsNetwork,
          Reason.nameNeedsNetwork => l.searchOfflineCode,
          _ => l.detailServerSilent,
        };
        // Where asking again cannot help, nobody is asked to wait.
        final waits =
            o.reason != Reason.eventGone &&
            o.reason != Reason.codeNeedsNetwork &&
            o.reason != Reason.nameNeedsNetwork;
        // Without a list, scanning again helps only once there is a network.
        final withoutList =
            o.reason == Reason.noList || o.reason == Reason.listTooOld;
        final next = retrying
            ? l.noteRetrying
            : o.notKept
            ? o.reason == Reason.serverSilent
                  ? l.noteTypedAgain
                  : l.noteTypedNotKept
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

/// `Freitag, 6 Uhr`: when a pass starts or ended. Further away than a week a
/// weekday says too little, so the date stands there.
String passTime(AppLocalizations l, DateTime at, DateTime now) {
  final locale = l.localeName;
  final local = at.toLocal();
  final day = local.difference(now).abs() < const Duration(days: 6)
      ? DateFormat.EEEE(locale).format(local)
      : DateFormat(l.dateLong, locale).format(local);
  final time = locale.startsWith('de') && local.minute == 0
      ? '${local.hour}'
      : clockTime(local, locale);
  return l.passWhen(day, time);
}
