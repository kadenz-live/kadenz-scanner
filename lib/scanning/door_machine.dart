/// The scanning state machine of one door. No widgets: the screen feeds it
/// codes and draws its [DoorState].
///
/// The rules it keeps:
///
/// * A code that stays in view counts once.
/// * A check that got no answer is repeated while the code is still in view,
///   with the same scan id: the server then gives its first answer again.
/// * A ticket this phone has let in is never a second first entry. Coming back
///   after a way out is another answer, and only the server or the list know it.
/// * The way is always said. An answer that does not repeat it is never a yes,
///   and the way never changes by itself.
/// * Once the server says this account may not work this door, the list goes
///   and the door closes.
/// * Scans waiting on this phone are sent before the server is asked again.
/// * The list for no network loads by itself, renews itself and takes over by
///   itself. A code it does not have is "not in the list", never "no ticket".
/// * No answer is ever turned into a verdict on a guest.
/// * A chip held to the phone is judged like the code of its ticket. Code and
///   chip of one ticket, read one after the other, are one showing, and the
///   answer says that it was read again.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/door_search.dart';
import '../models/door_way.dart';
import '../models/offline_manifest.dart';
import '../models/reconcile_result.dart';
import '../models/scan_status.dart';
import '../models/scanner_event.dart';
import '../models/validation_result.dart';
import '../screens/scan_history.dart';
import '../services/api_service.dart';
import '../services/offline_controller.dart';
import 'verdict.dart';

sealed class DoorState {
  const DoorState();
}

/// Nothing to show: the camera looks for a code.
final class Watching extends DoorState {
  const Watching();
}

/// A code was read and the answer is not there yet.
final class Checking extends DoorState {
  const Checking();
}

final class Answered extends DoorState {
  const Answered(
    this.outcome, {
    required this.serial,
    required this.asked,
    this.retrying = false,
    this.held = false,
    this.silent = false,
    this.again = false,
    this.chipId,
  });

  final Outcome outcome;

  /// Changes with every new answer: the cue to play sound and vibration.
  final int serial;

  /// What was checked, and how.
  final ScanRequest asked;

  /// The code or typed text that was checked.
  String get key => asked.value;

  /// The first answer shown again: no second sound.
  final bool silent;

  /// The same ticket was read once more, from its other side: code or chip.
  final bool again;

  /// The app is still asking by itself.
  final bool retrying;

  /// Stays on screen until it is closed or the next code is read.
  final bool held;

  /// The chip that stands for the ticket, where the server names one.
  final String? chipId;
}

/// How "let in" by name ended.
enum LetIn {
  admitted,
  alreadyIn,

  /// The server says that somebody was faster.
  someoneFaster,
  noNetwork,
  noAnswer,
  otherDay,
  gone,
  failed,

  /// The guest's voucher was used meanwhile.
  used,

  /// The invitation was taken back or is over.
  ended,

  /// No guests are let in at the moment.
  paused,
}

/// How tying a chip to a ticket, or ending one, went.
enum ChipResult {
  done,

  /// Not one of the chips that can stand for a ticket.
  notFit,

  /// It stands for another ticket of this event.
  taken,

  /// The ticket does not count any more.
  ticketOut,

  /// The ticket was not let in yet.
  notIn,

  /// The ticket itself has to be scanned first.
  notShown,
  noNetwork,
  noAnswer,
  failed,
}

@immutable
class DoorTiming {
  const DoorTiming({
    this.inView = const Duration(seconds: 3),
    this.yesFor = const Duration(seconds: 2),
    this.tieFor = const Duration(seconds: 5),
    this.otherFor = const Duration(seconds: 8),
    this.retryAfter = const Duration(seconds: 1),
    this.maxRetryAfter = const Duration(seconds: 10),
    this.attemptsBeforeList = 2,
    this.beatOnline = const Duration(seconds: 30),
    this.beatOffline = const Duration(seconds: 10),
    this.renewListAfter = const Duration(minutes: 5),
    this.backNotice = const Duration(seconds: 4),
    this.keepAttempt = const Duration(minutes: 2),
    this.sendBeforeCheck = const Duration(seconds: 4),
    this.readFor = const Duration(seconds: 3),
    this.chipAfter = const Duration(seconds: 1),
    this.renewListAfterChip = const Duration(minutes: 1),
  });

  /// A code seen again within this time is the same showing.
  final Duration inView;
  final Duration yesFor;

  /// A yes after which a chip may be tied, where chips are in use.
  final Duration tieFor;
  final Duration otherFor;
  final Duration retryAfter;
  final Duration maxRetryAfter;

  /// After this many unanswered checks the list takes over.
  final int attemptsBeforeList;

  /// How often counts are fetched and waiting scans are sent.
  final Duration beatOnline;
  final Duration beatOffline;
  final Duration renewListAfter;

  /// How long "back online" stays after sending.
  final Duration backNotice;

  /// How long an unanswered check is remembered.
  final Duration keepAttempt;

  /// How long a check waits for waiting scans to go out before the list
  /// answers instead. The sending itself goes on.
  final Duration sendBeforeCheck;

  /// With a screen reader no new code is taken for this long after an answer,
  /// so that it can be heard.
  final Duration readFor;

  /// A chip held to the phone during a check is read this long after its
  /// answer: a chip is felt once, not seen again like a code.
  final Duration chipAfter;

  /// The age at which the list is renewed once chips were tied or ended here.
  final Duration renewListAfterChip;
}

/// One check, with the way and place it was asked for.
class ScanRequest {
  ScanRequest(
    this.value, {
    this.typed = false,
    this.chip = false,
    this.way,
    this.place,
    this.confirm = false,
    this.byButton = false,
    this.scanId,
  });

  final String value;
  final bool typed;

  /// [value] is the number of a chip.
  final bool chip;

  /// Typed codes and chips do not come back by themselves, as a code in view
  /// does.
  bool get once => typed || chip;

  /// A chip's number apart from every code.
  String get key => chip ? 'chip|$value' : value;

  /// Set when the check starts, from what the phone says then.
  Direction? way;
  Place? place;
  final bool confirm;

  /// Asked by the button of an answer: nothing repeats by itself.
  final bool byButton;
  String? scanId;

  /// Changes whenever the way or the place is switched.
  int? epoch;

  String get attempt => '${way?.wire}|${place?.name}|$key';
}

/// A scan id that still waits for its answer.
class _Attempt {
  _Attempt(this.scanId, this.at);
  final String scanId;
  DateTime at;
}

class DoorMachine extends ChangeNotifier {
  DoorMachine({
    required this.api,
    required this.list,
    required this.event,
    DateTime Function()? clock,
    this.timing = const DoorTiming(),
  }) : _clock = clock ?? DateTime.now,
       _serverUsed = event.ticketsUsed,
       _total = event.ticketsTotal,
       _exits = event.exits,
       _reentry = event.reentry,
       _reentryBefore = event.reentryBefore,
       _reentryChangedAt = event.reentryChangedAt {
    list.addListener(_notify);
  }

  final ApiService api;
  final OfflineController list;
  final ScannerEvent event;
  final DoorTiming timing;
  final DateTime Function() _clock;

  final ScanHistory history = ScanHistory();

  /// Whether a screen reader is on: answers are then held by default.
  bool screenReader = false;

  bool _readsChips = false;

  /// Whether this phone can read chips right now. Without it nothing here
  /// speaks of chips.
  bool get readsChips => _readsChips;
  set readsChips(bool value) {
    if (value == _readsChips) return;
    _readsChips = value;
    _notify();
  }

  DoorState _state = const Watching();
  DateTime? _answeredAt;
  bool _offline = false;
  bool _sessionEnded = false;
  bool _accessLost = false;
  bool _paused = false;
  bool _inFlight = false;
  bool _gone = false;
  int _serial = 0;

  int _serverUsed;
  int _total;
  int _admittedSince = 0;

  int? _sending;
  ReconcileResult? _doubles;
  DateTime? _listLoadedAt;

  /// Apart from scanned and typed codes, which cannot start like this.
  static const String _byNamePrefix = 'door:';

  static bool _isByName(ScanRequest request) =>
      request.typed && request.value.startsWith(_byNamePrefix);

  /// What the search knows of those it sent out or back in: the answer of the
  /// server names nobody.
  final Map<String, Map<String, dynamic>> _named = {};

  final Map<String, DateTime> _seen = <String, DateTime>{};
  final Map<String, _Attempt> _unanswered = <String, _Attempt>{};

  /// The last answer of the server for each check, for a repeat.
  final Map<String, ({Outcome outcome, ScanStatus status})> _shown = {};

  /// The ticket last answered, to know it again from its other side: code or
  /// chip.
  ({
    String id,
    ScanRequest asked,
    Outcome outcome,
    String? chipId,
    DateTime at,
  })?
  _last;

  /// A chip held to the phone while a check was running.
  ({String uid, DateTime at})? _heldChip;
  Timer? _chipTimer;

  /// Chips were tied or ended here since the list was made.
  bool _chipsChanged = false;
  bool _tiedHere = false;

  Direction _way = Direction.enter;
  Place? _place;
  bool _askPlaceAgain = false;
  int _epoch = 0;

  bool _exits;
  Reentry _reentry;
  Reentry? _reentryBefore;
  DateTime? _reentryChangedAt;

  Timer? _clearTimer;
  Timer? _retryTimer;
  Timer? _beatTimer;
  Timer? _noticeTimer;

  Future<void> _restored = Future<void>.value();
  Future<bool>? _sendingNow;

  DoorState get state => _state;

  /// True while the list on this phone answers instead of the server.
  bool get offline => _offline;
  bool get sessionEnded => _sessionEnded;

  /// The account may not work this door any more. The screen leaves.
  bool get accessLost => _accessLost;

  /// Nothing more is checked or asked.
  bool get _closed => _gone || _sessionEnded || _accessLost;

  /// Set while waiting scans go out after the network came back.
  int? get sending => _sending;

  /// Conflicts to show after sending, until [dismissDoubles].
  ReconcileResult? get doubles => _doubles;

  int get waiting => list.queuedCount;

  /// Everybody let in for the first time.
  int get inside => _serverUsed + _admittedSince;
  int get total => _total;

  bool get exits => _exits || list.listSaysExits;
  Reentry get reentry => (_offline ? list.reentry : null) ?? _reentry;

  /// Whether people are scanned out tonight, or have been.
  bool get countsExits =>
      (exits && reentry == Reentry.scan) || list.outside.any;

  /// Null until somebody was scanned out. No count for fire safety.
  int? get insideNow {
    final outside = list.outside;
    if (!outside.any) return null;
    final now = inside - outside.out;
    return now < 0 ? 0 : now;
  }

  /// The place is asked for only where the event has passes.
  bool get hasPasses => list.hasPasses;
  bool get askPlace => hasPasses && (_place == null || _askPlaceAgain);

  Place get place =>
      list.isReady && !list.hasPasses ? Place.door : _place ?? Place.door;

  /// Backstage and at the pit there is no way in or out.
  Direction get way => place == Place.door ? _way : Direction.enter;

  /// A phone that stands on "out" keeps its switch: nothing turns it back by
  /// itself.
  bool get showWays =>
      place == Place.door &&
      ((exits && reentry == Reentry.scan) || _way == Direction.leave);

  void setWay(Direction value) {
    if (value == _way) return;
    _way = value;
    _epoch++;
    dismiss();
    unawaited(list.saveWay(value));
  }

  void setPlace(Place value) {
    _place = value;
    _askPlaceAgain = false;
    _epoch++;
    dismiss();
    unawaited(list.savePlace(value));
  }

  /// Restores the stored list, sends what waits, loads a fresh list and starts
  /// the heartbeat.
  Future<void> open() async {
    _restored = _restore();
    await _restored;
    if (_gone) return;
    if (list.queuedCount > 0) {
      _admittedSince = list.queuedFirstEntries;
      await _sendWaiting();
    }
    if (_closed) return;
    await _loadList();
    if (_closed) return;
    await _refreshCounts();
    if (!_closed) _scheduleBeat();
  }

  Future<void> _restore() async {
    await list.restore();
    _way = await list.takeWay();
    _place = await list.storedPlace();
    _notify();
  }

  /// A scan source reports [payload]: the camera today, any [Stream] of codes.
  /// The same code reported again while it stays in view changes nothing.
  void see(String payload) => _see(ScanRequest(payload));

  /// A chip with the number [uid] was held to the phone.
  void seeChip(String uid) => _see(ScanRequest(uid, chip: true));

  void _see(ScanRequest request) {
    // Nothing is checked before the phone knows where it stands.
    if (_closed || _paused || request.value.isEmpty || askPlace) return;
    final now = _clock();
    final last = _seen[request.key];
    if (last != null && now.difference(last) < timing.inView) {
      _seen[request.key] = now;
      return;
    }
    if (_inFlight) {
      // A code is picked up again once the running check is done. A chip is
      // not: it is kept.
      if (request.chip) _heldChip = (uid: request.value, at: now);
      return;
    }
    final answeredAt = _answeredAt;
    // Holding a chip to the phone is meant, also over a spoken answer.
    if (screenReader &&
        !request.chip &&
        _state is Answered &&
        answeredAt != null &&
        now.difference(answeredAt) < timing.readFor) {
      return;
    }
    _seen
      ..removeWhere((_, at) => now.difference(at) >= timing.inView)
      ..[request.key] = now;
    unawaited(_check(request, 1));
  }

  void _takeHeldChip() {
    final held = _heldChip;
    _heldChip = null;
    _chipTimer?.cancel();
    if (held == null || _gone) return;
    // Long ago it was held there by somebody who has given up.
    if (_clock().difference(held.at) >= timing.inView) return;
    _chipTimer = Timer(timing.chipAfter, () => seeChip(held.uid));
  }

  /// The ticket a chip can be tied to from this answer: a free or guest ticket
  /// whose person is in. Null where there is nothing to offer.
  String? tiesFrom(Answered answer) =>
      _tiesFrom(answer.asked, answer.outcome) &&
          // One that is in already keeps its chip, unless the name says whose
          // ticket it is.
          (answer.outcome.verdict != Verdict.alreadyIn ||
              event.names ||
              !replacesChip(answer))
      ? answer.outcome.ticketId
      : null;

  bool _tiesFrom(ScanRequest asked, Outcome outcome) =>
      _readsChips &&
      // A chip shows no ticket: then only who may search by name ties another.
      (!asked.chip || event.names) &&
      asked.way == Direction.enter &&
      asked.place == Place.door &&
      // Also later, at a table for the chips, where the ticket is in already.
      (outcome.verdict == Verdict.yes ||
          outcome.verdict == Verdict.alreadyIn) &&
      outcome.ticketId != null;

  /// Whether a chip has to be expected here: the list knows some, or this phone
  /// has tied one.
  bool get hasChips => _tiedHere || list.hasChips;

  /// Whether tying a chip to the ticket of this answer ends another one. The
  /// server names the chip with each answer; the list is asked only where it
  /// answered, since it may still have a chip that was just removed.
  bool replacesChip(Answered answer) {
    final id = answer.outcome.ticketId;
    return answer.chipId != null ||
        (answer.outcome.fromList && id != null && list.hasChip(id));
  }

  /// Ties the chip [uid] to the ticket. Safe to repeat after a lost answer.
  /// The chip's id comes with [ChipResult.done], and with [ChipResult.taken]
  /// where the server says which one it is. [shown] is the check that let the
  /// ticket in: its code goes along.
  Future<({ChipResult result, String? chipId})> tieChip(
    String ticketId,
    String uid, {
    ScanRequest? shown,
  }) async {
    await _restored;
    // The server ties only who it knows to be in.
    await _sendBeforeAsking(evenOffline: true);
    final code = shown == null || shown.chip || _isByName(shown) ? null : shown;
    final answer = await _askChip(
      () => api.tieChip(
        event.id,
        ticketId,
        uid,
        payload: code == null || code.typed ? null : code.value,
        code: code != null && code.typed ? code.value : null,
      ),
    );
    if (answer.result == ChipResult.done) {
      _tiedHere = true;
      // Still lying on the phone, it is not a guest.
      _seen[ScanRequest(uid, chip: true).key] = _clock();
    }
    return (result: answer.result, chipId: answer.value);
  }

  /// Ends the chip with the id [chipId]: its ticket counts on without it.
  Future<ChipResult> endChip(String chipId) async {
    final answer = await _askChip(() async {
      await api.endChip(event.id, chipId);
      return chipId;
    });
    return answer.result;
  }

  Future<({ChipResult result, String? value})> _askChip(
    Future<String> Function() call,
  ) async {
    ({ChipResult result, String? value}) failed(ChipResult why) =>
        (result: why, value: null);
    if (_closed) return failed(ChipResult.failed);
    try {
      final value = await call();
      _chipsChanged = true;
      return (result: ChipResult.done, value: value);
    } on NoNetworkException {
      if (list.isReady) _goOffline();
      return failed(ChipResult.noNetwork);
    } on ServerSilentException {
      return failed(ChipResult.noAnswer);
    } on SessionEndedException {
      _endSession();
      return failed(ChipResult.failed);
    } on ForbiddenException {
      _loseAccess();
      return failed(ChipResult.failed);
    } on UnexpectedAnswerException catch (e) {
      return switch (e.code) {
        'chip_not_fit' => failed(ChipResult.notFit),
        'chip_taken' => (result: ChipResult.taken, value: e.chipId),
        'chip_ticket_out' => failed(ChipResult.ticketOut),
        'chip_not_in' => failed(ChipResult.notIn),
        'chip_ticket_not_shown' => failed(ChipResult.notShown),
        _ => failed(ChipResult.failed),
      };
    } on ApiException {
      return failed(ChipResult.failed);
    }
  }

  /// A whole code typed by hand: `TIX-…`, `PASS-…` or the twelve characters
  /// alone.
  Future<void> typed(String code) async {
    if (_closed || _inFlight) return;
    await _check(ScanRequest(code, typed: true), 1);
  }

  /// The button on the answer with this [serial].
  Future<void> act(int serial) async {
    final current = _state;
    if (current is! Answered || current.serial != serial) return;
    if (_closed || _inFlight) return;
    final action = current.outcome.action;
    if (action == null) return;
    final asked = current.asked;
    final next = switch (action) {
      AnswerAction.goesOut => ScanRequest(
        asked.value,
        typed: asked.typed,
        chip: asked.chip,
        way: Direction.leave,
        place: asked.place,
        byButton: true,
      ),
      // The same scan id: it is the answer to the server's own question.
      AnswerAction.comeInAnyway => ScanRequest(
        asked.value,
        typed: asked.typed,
        chip: asked.chip,
        way: Direction.enter,
        place: asked.place,
        confirm: true,
        byButton: true,
        scanId: asked.scanId,
      ),
    };
    await _check(next, 1);
  }

  Future<DoorSearchResult> search(String query) async {
    // Where somebody is must not be behind what this phone did without a
    // network.
    await _sendBeforeAsking(evenOffline: true);
    try {
      return await api.searchDoor(event.id, query);
    } on SessionEndedException {
      _endSession();
      rethrow;
    } on ForbiddenException {
      _loseAccess();
      rethrow;
    }
  }

  /// Lets one free place in by name. Repeating it after a lost answer is safe:
  /// it carries the same scan id.
  Future<LetIn> letIn(String doorCodeId) async {
    await _restored;
    if (_closed) return LetIn.failed;
    if (list.hasAdmitted(doorCodeId)) return LetIn.alreadyIn;
    // Apart from scanned codes, which cannot start like this.
    final key = 'let-in:$doorCodeId';
    final scanId = _scanIdFor(key);
    final answer = await _byName(
      key,
      () => api.letIn(
        event.id,
        doorCodeId,
        scanId: scanId,
        deviceId: list.deviceId,
      ),
    );
    final value = answer.value;
    if (value == null) return answer.failure;
    return _admittedByName(doorCodeId, value.alreadyIn, value.lastIn);
  }

  /// Issues the ticket of an invited guest and lets them in. [number] is 0 for
  /// the guest, above that for who comes along.
  Future<({LetIn outcome, String? ticketId})> admitGuest(
    String invitationId,
    int number,
  ) async {
    await _restored;
    if (_closed) return (outcome: LetIn.failed, ticketId: null);
    final key = 'guest:$invitationId:$number';
    final scanId = _scanIdFor(key);
    final answer = await _byName(
      key,
      () => api.admitGuest(event.id, invitationId, number, scanId: scanId),
    );
    final value = answer.value;
    if (value == null) return (outcome: answer.failure, ticketId: null);
    return (
      outcome: await _admittedByName(
        value.ticketId,
        value.alreadyIn,
        value.lastIn,
      ),
      ticketId: value.ticketId,
    );
  }

  /// Whether somebody can be scanned out here tonight.
  bool get canGoOut => _canGoOut(Place.door);

  /// Somebody found by name goes [way]: judged and shown like a scan. Only
  /// where there is no answer does this say why.
  Future<LetIn> scanByName(
    String doorCodeId,
    Direction way, {
    required String name,
    required int number,
    String? guestOf,
  }) async {
    await _restored;
    if (_closed || _inFlight) return LetIn.failed;
    await _sendBeforeAsking(evenOffline: true);
    if (_closed) return LetIn.failed;
    final value = '$_byNamePrefix$doorCodeId';
    _named[value] = {
      'id': doorCodeId,
      'holder_name': name,
      'number': number,
      'guest_of': ?guestOf,
    };
    final asked = ScanRequest(value, typed: true, way: way, place: Place.door)
      ..epoch = _epoch;
    final key = asked.attempt;
    asked.scanId = _scanIdFor(key);
    final answer = await _byName(key, () => _askByName(asked));
    final result = answer.value;
    if (result == null) return answer.failure;
    await _answerOnline(asked, result);
    return LetIn.admitted;
  }

  Future<ValidationResult> _askByName(ScanRequest request) async {
    final result = await api.scanByName(
      event.id,
      request.value.substring(_byNamePrefix.length),
      direction: request.way!,
      scanId: request.scanId,
      deviceId: list.deviceId,
      confirm: request.confirm,
    );
    return result.withTicket({...?result.ticket, ...?_named[request.value]});
  }

  /// Lets the holder of a pass through by name. The answer is shown like that
  /// of a scan; only where there is none does this say why.
  Future<LetIn> admitPass(String passId) async {
    await _restored;
    if (_closed || _inFlight) return LetIn.failed;
    final asked = ScanRequest(
      'pass:$passId',
      typed: true,
      way: way,
      place: place,
    )..epoch = _epoch;
    final answer = await _byName(
      asked.value,
      () => api.admitPass(event.id, passId, asked.place!),
    );
    final result = answer.value;
    if (result == null) return answer.failure;
    final outcome = _passAnswer(asked, result);
    if (outcome == null) return LetIn.failed;
    _answer(asked, outcome);
    return LetIn.admitted;
  }

  /// One call for somebody found by name. What goes wrong is never a verdict.
  Future<({T? value, LetIn failure})> _byName<T>(
    String key,
    Future<T> Function() call,
  ) async {
    ({T? value, LetIn failure}) failed(LetIn why) =>
        (value: null, failure: why);
    try {
      final value = await call();
      _unanswered.remove(key);
      return (value: value, failure: LetIn.failed);
    } on NoNetworkException {
      _touch(key);
      if (list.isReady) _goOffline();
      return failed(LetIn.noNetwork);
    } on ServerSilentException {
      _touch(key);
      return failed(LetIn.noAnswer);
    } on SessionEndedException {
      _endSession();
      return failed(LetIn.failed);
    } on ForbiddenException {
      _loseAccess();
      return failed(LetIn.failed);
    } on UnexpectedAnswerException catch (e) {
      _unanswered.remove(key);
      return failed(switch (e.code) {
        'door_closed' => LetIn.otherDay,
        'invitation_used' => LetIn.used,
        'invitation_ended' => LetIn.ended,
        'invitation_paused' => LetIn.paused,
        _ => e.statusCode == 404 ? LetIn.gone : LetIn.failed,
      });
    } on ApiException {
      return failed(LetIn.failed);
    }
  }

  Future<LetIn> _admittedByName(
    String ticketId,
    bool alreadyIn,
    DateTime? lastIn,
  ) async {
    if (alreadyIn) {
      history.push(Verdict.alreadyIn, _clock());
      _notify();
      await list.recordAdmission(ticketId, lastIn);
      return LetIn.someoneFaster;
    }
    _admittedSince++;
    history.push(Verdict.yes, _clock());
    _notify();
    await list.recordAdmission(ticketId, list.now());
    return LetIn.admitted;
  }

  /// Loads the list for no network now; false if that did not work.
  Future<bool> reloadList() => _loadList();

  /// A tap on the answer: the first holds it, the next closes it.
  void tapAnswer() {
    final current = _state;
    if (current is! Answered) return;
    if (current.held) {
      dismiss();
      return;
    }
    _clearTimer?.cancel();
    _show(
      Answered(
        current.outcome,
        serial: current.serial,
        asked: current.asked,
        retrying: current.retrying,
        silent: current.silent,
        again: current.again,
        chipId: current.chipId,
        held: true,
      ),
    );
  }

  /// No codes are read while another screen covers the camera.
  void pause() {
    _paused = true;
    _heldChip = null;
    _chipTimer?.cancel();
    _retryTimer?.cancel();
    _settle();
  }

  void resume() => _paused = false;

  Future<void> resumeSession() async {
    _sessionEnded = false;
    _notify();
    await open();
  }

  void dismiss() {
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    _show(const Watching());
  }

  void dismissDoubles() {
    _doubles = null;
    _notify();
  }

  // --- checking ------------------------------------------------------------

  Future<void> _check(ScanRequest request, int attempt) async {
    _inFlight = true;
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    if (attempt == 1) _show(const Checking());
    try {
      await _restored;
      request
        ..way ??= way
        ..place ??= place
        ..epoch ??= _epoch;
      await _sendBeforeAsking();
      if (_closed) return;
      // A name is not on the list: only the server can answer for it.
      if (_offline && list.isReady && !_isByName(request)) {
        await _checkWithList(request);
      } else {
        await _checkOnline(request, attempt);
      }
    } catch (_) {
      // Storage or anything unforeseen: no verdict on the guest.
      _answer(
        request,
        const Outcome(Verdict.notChecked, reason: Reason.unknownAnswer),
      );
    } finally {
      _inFlight = false;
      _takeHeldChip();
    }
  }

  /// Whether the ticket [id] was just answered from its other side: somebody
  /// holds up code and chip.
  bool _isOtherSide(String? id, ScanRequest request) {
    final last = _last;
    return last != null &&
        last.id == id &&
        !request.byButton &&
        last.asked.chip != request.chip &&
        last.asked.way == request.way &&
        last.asked.place == request.place &&
        _clock().difference(last.at) < timing.inView;
  }

  void _remember(
    String? id,
    ScanRequest request,
    Outcome outcome, {
    String? chipId,
  }) {
    if (id == null) return;
    _last = (
      id: id,
      asked: request,
      outcome: outcome,
      chipId: chipId,
      at: _clock(),
    );
  }

  /// The first answer stays as it was, with its buttons, and says that the same
  /// ticket was read again. No sound, and nothing is counted.
  void _sayAgain({String? chipId}) {
    final last = _last!;
    _answer(
      last.asked,
      last.outcome,
      silent: true,
      again: true,
      chipId: last.chipId ?? chipId,
    );
  }

  /// The server has to know what this phone already let in and out.
  Future<void> _sendBeforeAsking({bool evenOffline = false}) async {
    if ((_offline && !evenOffline) || list.queuedCount == 0) return;
    await _sendWaiting().timeout(
      timing.sendBeforeCheck,
      onTimeout: () {
        _goOffline();
        return false;
      },
    );
  }

  Future<void> _checkOnline(ScanRequest request, int attempt) async {
    final key = request.attempt;
    final given = request.scanId;
    if (given != null) _unanswered[key] = _Attempt(given, _clock());
    final scanId = request.scanId = _scanIdFor(key);
    final ValidationResult result;
    try {
      result = _isByName(request)
          ? await _askByName(request)
          : request.chip
          ? await api.validateChip(
              uid: request.value,
              eventId: event.id,
              direction: request.way!,
              place: request.place!,
              scanId: scanId,
              deviceId: list.deviceId,
              confirm: request.confirm,
            )
          : request.typed
          ? await api.validateByCode(
              eventId: event.id,
              code: request.value,
              direction: request.way!,
              place: request.place!,
              scanId: scanId,
              deviceId: list.deviceId,
              confirm: request.confirm,
            )
          : await api.validate(
              payload: request.value,
              eventId: event.id,
              direction: request.way!,
              place: request.place!,
              scanId: scanId,
              deviceId: list.deviceId,
              confirm: request.confirm,
            );
    } on NoNetworkException {
      _touch(key);
      _goOffline();
      if (list.isReady) {
        await _checkWithList(request);
      } else {
        _failed(request, attempt, Reason.noList);
      }
      return;
    } on ServerSilentException catch (e) {
      _touch(key);
      // A typed code or a chip is not seen again by itself: it is asked once
      // more at once, and then the list answers, where it knows codes.
      final byList = request.chip
          ? list.isReady
          : request.typed && !_isByName(request) && list.typesCodes;
      if (byList &&
          e.statusCode != 429 &&
          attempt < timing.attemptsBeforeList) {
        await _checkOnline(request, attempt + 1);
        return;
      }
      // "Too many requests" is an answer: nothing was checked.
      if (e.statusCode == 429 ||
          attempt < timing.attemptsBeforeList ||
          !list.isReady ||
          (request.once && !byList)) {
        _failed(request, attempt, Reason.serverSilent);
        return;
      }
      _goOffline();
      if (request.byButton || request.once || _stillThere(request)) {
        await _checkWithList(request);
      } else {
        _answer(
          request,
          const Outcome(Verdict.notChecked, reason: Reason.serverSilent),
        );
      }
      return;
    } on SessionEndedException {
      _endSession();
      return;
    } on ForbiddenException {
      _loseAccess();
      return;
    } on UnexpectedAnswerException catch (e) {
      final reason = e.statusCode == 404
          ? Reason.eventGone
          : Reason.unknownAnswer;
      _answer(request, Outcome(Verdict.notChecked, reason: reason));
      return;
    }
    _unanswered.remove(key);
    if (!_gone) await _answerOnline(request, result);
  }

  static const Outcome _unreadable = Outcome(
    Verdict.notChecked,
    reason: Reason.unknownAnswer,
  );

  Future<void> _answerOnline(
    ScanRequest request,
    ValidationResult result,
  ) async {
    if (list.queuedCount == 0) _offline = false;
    final status = result.scanStatus;
    final out = request.way == Direction.leave;
    // By name a server without ways says no to everything, and a refusal does
    // not repeat the way.
    final byName = _isByName(request);
    final echoed = result.direction == request.way!.wire;

    // A server that does not say the way back has not understood it: it would
    // take a way out for a way in.
    final saysWhere =
        status == ScanStatus.alreadyUsed ||
        status == ScanStatus.alreadyOut ||
        status == ScanStatus.notInYet ||
        status == ScanStatus.justLeft ||
        status == ScanStatus.noReentry ||
        status == ScanStatus.noExit;
    final yes =
        status == ScanStatus.ok ||
        status == ScanStatus.returned ||
        status == ScanStatus.wentOut ||
        status == ScanStatus.passOk;
    final wrongWay =
        (status == ScanStatus.wentOut && !out) ||
        (out && (status == ScanStatus.ok || status == ScanStatus.returned));
    if ((yes && (!result.ok || !echoed)) ||
        (out && saysWhere && !echoed && !byName) ||
        wrongWay) {
      _answer(request, _unreadable);
      return;
    }

    final passAnswer = _passAnswer(request, result);
    if (passAnswer != null) {
      _answer(request, passAnswer, chipId: result.chipId);
      return;
    }

    final again =
        result.repeat ||
        status == ScanStatus.alreadyUsed ||
        status == ScanStatus.alreadyOut;
    if (again && _isOtherSide(result.ticketId, request)) {
      _sayAgain(chipId: result.chipId);
      return;
    }

    final key = request.attempt;
    final shown = _shown[key];
    if (result.repeat && shown != null && shown.status == status) {
      _answer(request, shown.outcome, silent: true, chipId: result.chipId);
      return;
    }

    final id = result.ticketId;
    Outcome outcome;
    Future<void> Function()? then;
    switch (status) {
      case ScanStatus.ok
          when !result.repeat && id != null && list.hasAdmitted(id):
        // Let in on this phone before, whatever the server knows of it.
        final since = (await list.admissionTimes())[id];
        outcome = _withTicket(Verdict.alreadyIn, request, result, since: since);
      case ScanStatus.ok || ScanStatus.returned:
        if (status == ScanStatus.ok && !result.repeat) _admittedSince++;
        outcome = _withTicket(
          Verdict.yes,
          request,
          result,
          reason: status == ScanStatus.returned ? Reason.back : Reason.none,
        );
        if (id != null) then = () => list.recordAdmission(id, list.now());
      case ScanStatus.wentOut:
        outcome = _withTicket(Verdict.wentOut, request, result);
        if (id != null) then = () => list.recordExit(id);
      case ScanStatus.alreadyUsed:
        final free = _isFree(request, result);
        final understood = byName || echoed;
        outcome = _withTicket(
          Verdict.alreadyIn,
          request,
          result,
          since: result.lastInAt ?? result.checkedInAt,
          action: understood && !out && free && _canGoOut(request.place!)
              ? AnswerAction.goesOut
              : null,
        );
        if (id != null && understood && !out) {
          then = () => list.recordInside(id);
        }
      default:
        outcome = _refusal(request, result);
    }
    _shown[key] = (outcome: outcome, status: status);
    _remember(id, request, outcome, chipId: result.chipId);
    _answer(request, outcome, chipId: result.chipId);
    await then?.call();
  }

  /// A free or a guest ticket: they alone go out again and carry chips.
  static bool _isFree(ScanRequest request, ValidationResult result) =>
      _isByName(request) ||
      result.source == 'free_place' ||
      result.source == 'guest';

  bool _canGoOut(Place at) =>
      at == Place.door && exits && reentry == Reentry.scan;

  /// Every answer about a pass, or null for one about a ticket.
  Outcome? _passAnswer(ScanRequest request, ValidationResult result) {
    final at = request.place!;
    final named =
        OfflineManifest.namesPass(request.value) == true ||
        request.value.startsWith('PASS-') ||
        request.value.startsWith('pass:');
    final info = PassInfo(
      kind: result.passKind ?? '',
      name: result.passName,
      act: result.passAct,
      outlet: result.passOutlet,
      companion: result.passNumber > 0,
      areas: result.passAreas,
      validFrom: result.passValidFrom,
      validUntil: result.passValidUntil,
    );
    Outcome of(Verdict verdict, [Reason reason = Reason.none]) =>
        Outcome(verdict, reason: reason, pass: info, place: at);
    return switch (result.scanStatus) {
      ScanStatus.passOk => result.ok ? of(Verdict.yes) : _unreadable,
      ScanStatus.frontOnly => of(Verdict.frontOnly),
      ScanStatus.passNotYet => of(Verdict.passNotYet),
      ScanStatus.passOver => of(Verdict.passOver),
      ScanStatus.passEnded => of(Verdict.notValid, Reason.passEnded),
      ScanStatus.passOnly => of(Verdict.passOnly),
      ScanStatus.notForThisEvent when named => of(Verdict.otherEvent),
      ScanStatus.invalidPlace => _wrongPlace(),
      _ => null,
    };
  }

  /// The server does not know this place: ask again.
  Outcome _wrongPlace() {
    _askPlaceAgain = true;
    return const Outcome(Verdict.notChecked, reason: Reason.appTooOld);
  }

  Outcome _withTicket(
    Verdict verdict,
    ScanRequest request,
    ValidationResult result, {
    Reason reason = Reason.none,
    DateTime? since,
    AnswerAction? action,
  }) => Outcome(
    verdict,
    reason: reason,
    holderName: result.holderName.isEmpty ? null : result.holderName,
    number: result.number,
    ticketType: result.ticketTypeName.isEmpty ? null : result.ticketTypeName,
    guestOf: result.guestOf,
    since: since,
    action: action,
    place: request.place!,
    reentry: exits ? reentry : null,
    stampBefore: _stampBefore(
      result.reentryBefore == null
          ? _reentryBefore
          : Reentry.fromWire(result.reentryBefore),
      result.reentryChangedAt ?? _reentryChangedAt,
    ),
    ticketId: _isFree(request, result) ? result.ticketId : null,
  );

  /// Once the host switched away from stamps, one from before is still good.
  DateTime? _stampBefore(Reentry? before, DateTime? changedAt) =>
      before == Reentry.stamp && reentry != Reentry.stamp ? changedAt : null;

  static const String _chipUnknown = 'chip_unknown';

  Outcome _refusal(ScanRequest request, ValidationResult result) {
    final noTicket = Outcome(
      Verdict.noTicket,
      reason: request.chip
          ? Reason.chipUnknown
          : request.typed
          ? Reason.typedUnknown
          : Reason.none,
      orByName: request.chip && event.names,
    );
    // Said as the status or beside it.
    if (request.chip && [result.reason, result.status].contains(_chipUnknown)) {
      return noTicket;
    }
    Outcome notValid(Reason reason) =>
        Outcome(Verdict.notValid, reason: reason);
    Outcome since(Verdict verdict, AnswerAction? action) => _withTicket(
      verdict,
      request,
      result,
      since: result.lastOutAt,
      action: action,
    );
    return switch (result.scanStatus) {
      ScanStatus.justLeft => since(Verdict.justLeft, AnswerAction.comeInAnyway),
      ScanStatus.alreadyOut => since(Verdict.alreadyOut, null),
      ScanStatus.notInYet => _withTicket(Verdict.notInYet, request, result),
      ScanStatus.noReentry => _withTicket(Verdict.noReentry, request, result),
      ScanStatus.noExit => _withTicket(Verdict.noExit, request, result),
      ScanStatus.scanIdUsed => const Outcome(
        Verdict.notChecked,
        reason: Reason.scanAgain,
      ),
      ScanStatus.invalidDirection || ScanStatus.invalidScanId => const Outcome(
        Verdict.notChecked,
        reason: Reason.appTooOld,
      ),
      ScanStatus.notForThisEvent => const Outcome(Verdict.otherEvent),
      ScanStatus.doorClosed => Outcome(
        Verdict.otherDay,
        eventTitle: result.eventTitle.isEmpty ? null : result.eventTitle,
        eventStartsAt: result.eventStartsAt,
      ),
      ScanStatus.revoked => notValid(Reason.withdrawn),
      ScanStatus.versionMismatch => notValid(Reason.outdatedCode),
      ScanStatus.eventCancelled => notValid(Reason.cancelled),
      ScanStatus.eventNotScannable => notValid(Reason.held),
      ScanStatus.eventCutoffReached => notValid(Reason.over),
      ScanStatus.unknown || ScanStatus.invalidSignature => noTicket,
      // A yes without `ok: true` is as unreadable as a status from the future.
      ScanStatus.ok ||
      ScanStatus.returned ||
      ScanStatus.wentOut ||
      ScanStatus.alreadyUsed ||
      ScanStatus.passOk ||
      ScanStatus.frontOnly ||
      ScanStatus.passNotYet ||
      ScanStatus.passOver ||
      ScanStatus.passEnded ||
      ScanStatus.passOnly ||
      ScanStatus.invalidPlace ||
      ScanStatus.unrecognised => _unreadable,
    };
  }

  Future<void> _checkWithList(ScanRequest request) async {
    _dropOldAttempts();
    final at = request.place!;
    // A name is not on the list of this phone; only a code is.
    if (_isByName(request)) {
      _answer(
        request,
        const Outcome(Verdict.notChecked, reason: Reason.nameNeedsNetwork),
      );
      return;
    }
    // Before the list judges it: judging counts.
    final id = list.ticketIdOf(
      request.value,
      typed: request.typed,
      chip: request.chip,
    );
    if (id != null && !list.isListStale && _isOtherSide(id, request)) {
      _unanswered.remove(request.attempt);
      _sayAgain();
      return;
    }
    final result = await list.validateOffline(
      request.value,
      scanId: _unanswered[request.attempt]?.scanId ?? request.scanId,
      way: request.way!,
      place: at,
      confirm: request.confirm,
      typed: request.typed,
      chip: request.chip,
    );
    if (_accessLost) return;
    if (result.status == 'needs_network') {
      _answer(
        request,
        const Outcome(Verdict.notChecked, reason: Reason.codeNeedsNetwork),
      );
      return;
    }
    final listAt = list.manifestGeneratedAt;
    final free = result.source == 'free_place';
    final stamp = _stampBefore(list.reentryBefore, list.reentryChangedAt);

    Outcome of(
      Verdict verdict, {
      Reason reason = Reason.none,
      DateTime? since,
      AnswerAction? action,
    }) => Outcome(
      verdict,
      reason: reason,
      since: since,
      listAt: listAt,
      action: action,
      place: at,
      reentry: exits ? reentry : null,
      stampBefore: stamp,
      pass: result.pass == null
          ? null
          : PassInfo(
              kind: result.passKind ?? '',
              areas: result.passAreas,
              validFrom: result.passValidFrom,
              validUntil: result.passValidUntil,
            ),
      ticketId: free ? id : null,
    );

    final Outcome outcome;
    switch (result.status) {
      case 'ok':
        _admittedSince++;
        outcome = of(Verdict.yes);
      case 'returned':
        outcome = of(Verdict.yes, reason: Reason.back);
      case 'pass_ok':
        outcome = of(Verdict.yes);
      case 'went_out':
        outcome = of(Verdict.wentOut);
      case 'already_used':
        outcome = of(
          Verdict.alreadyIn,
          since: result.lastInAt ?? result.checkedInAt,
          action: request.way == Direction.enter && free && _canGoOut(at)
              ? AnswerAction.goesOut
              : null,
        );
      case 'just_left':
        outcome = of(
          Verdict.justLeft,
          since: result.lastOutAt,
          action: AnswerAction.comeInAnyway,
        );
      case 'already_out':
        outcome = of(Verdict.alreadyOut, since: result.lastOutAt);
      case 'not_in_yet':
        outcome = of(Verdict.notInYet);
      case 'no_reentry':
        outcome = of(Verdict.noReentry);
      case 'no_exit':
        outcome = of(Verdict.noExit);
      case 'front_only':
        outcome = of(Verdict.frontOnly);
      case 'pass_not_yet':
        outcome = of(Verdict.passNotYet);
      case 'pass_over':
        outcome = of(Verdict.passOver);
      case 'pass_ended':
        outcome = of(Verdict.notValid, reason: Reason.passEnded);
      case 'pass_only':
        outcome = of(Verdict.passOnly);
      case 'void':
        outcome = of(Verdict.notValid, reason: Reason.listInvalid);
      case 'not_found':
        outcome = of(
          Verdict.notInList,
          reason: request.chip ? Reason.chipUnknown : Reason.none,
        );
      case 'unreadable':
        outcome = _unreadable;
      case 'manifest_stale':
        outcome = Outcome(
          Verdict.notChecked,
          reason: Reason.listTooOld,
          notKept: request.typed,
        );
      default:
        outcome = Outcome(
          Verdict.notChecked,
          reason: Reason.noList,
          notKept: request.typed,
        );
    }
    _unanswered.remove(request.attempt);
    _remember(result.ticketId, request, outcome);
    _answer(request, outcome);
  }

  void _failed(ScanRequest request, int attempt, Reason reason) {
    final retry =
        !request.once &&
        !request.byButton &&
        !_paused &&
        request.epoch == _epoch;
    _answer(
      request,
      Outcome(
        Verdict.notChecked,
        reason: reason,
        notKept: request.typed && !_isByName(request),
      ),
      retrying: retry,
    );
    if (!retry || _gone) return;
    var wait = timing.retryAfter * (1 << (attempt - 1).clamp(0, 6));
    if (wait > timing.maxRetryAfter) wait = timing.maxRetryAfter;
    _retryTimer = Timer(wait, () {
      // Nobody is let in who has already walked away.
      if (_stillThere(request)) {
        unawaited(_check(request, attempt + 1));
      } else {
        _settle();
      }
    });
  }

  bool _stillThere(ScanRequest request) {
    final last = _seen[request.key];
    return last != null && _clock().difference(last) < timing.inView;
  }

  /// The scan id of the check [key], the same until it got an answer.
  String _scanIdFor(String key) {
    _dropOldAttempts();
    final held = _unanswered[key] ??= _Attempt(list.newScanId(), _clock());
    held.at = _clock();
    return held.scanId;
  }

  void _touch(String key) => _unanswered[key]?.at = _clock();

  void _dropOldAttempts() {
    final now = _clock();
    _unanswered.removeWhere(
      (_, attempt) => now.difference(attempt.at) > timing.keepAttempt,
    );
  }

  void _answer(
    ScanRequest request,
    Outcome outcome, {
    bool retrying = false,
    bool silent = false,
    bool again = false,
    String? chipId,
  }) {
    if (_gone || _accessLost) return;
    final current = _state;
    final repeat =
        current is Answered &&
        current.retrying &&
        current.asked.key == request.key &&
        current.outcome.verdict == outcome.verdict &&
        current.outcome.reason == outcome.reason;
    if (!repeat) {
      if (!silent) history.push(outcome.verdict, _clock());
      _answeredAt = _clock();
    }
    final held = screenReader || (repeat && current.held);
    _clearTimer?.cancel();
    _show(
      Answered(
        outcome,
        serial: repeat ? current.serial : ++_serial,
        asked: request,
        retrying: retrying,
        held: held,
        silent: silent,
        again: again,
        chipId: chipId,
      ),
    );
    if (!retrying && !held) _clearLater(request, outcome);
  }

  /// Stops asking; the answer on screen clears like any other.
  void _settle() {
    final current = _state;
    if (current is! Answered || !current.retrying) return;
    _show(
      Answered(
        current.outcome,
        serial: current.serial,
        asked: current.asked,
        held: current.held,
      ),
    );
    if (!current.held) _clearLater(current.asked, current.outcome);
  }

  void _clearLater(ScanRequest asked, Outcome outcome) {
    _clearTimer?.cancel();
    // A yes is quick; one with something to read or to tap stays. The offer to
    // tie a chip holds nothing up where nobody uses them, or has one already.
    final quick =
        outcome.verdict == Verdict.yes &&
        outcome.pass == null &&
        outcome.reason != Reason.back;
    _clearTimer = Timer(
      !quick
          ? timing.otherFor
          : hasChips && !asked.chip && _tiesFrom(asked, outcome)
          ? timing.tieFor
          : timing.yesFor,
      () => _show(const Watching()),
    );
  }

  void _show(DoorState state) {
    _state = state;
    _notify();
  }

  // --- network, list, counts ----------------------------------------------

  void _goOffline() {
    if (_gone || _offline) return;
    _offline = true;
    _sending = null;
    _scheduleBeat();
    _notify();
  }

  void _endSession() {
    if (_gone || _sessionEnded) return;
    _sessionEnded = true;
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    _beatTimer?.cancel();
    _show(const Watching());
  }

  void _loseAccess() {
    if (_closed) return;
    _accessLost = true;
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    _beatTimer?.cancel();
    _noticeTimer?.cancel();
    unawaited(list.withdraw());
    _show(const Watching());
  }

  Future<bool> _sendWaiting() =>
      _sendingNow ??= _send().whenComplete(() => _sendingNow = null);

  Future<bool> _send() async {
    try {
      final result = await list.reconcile();
      if (result.hasConflicts || _doubles != null) {
        _doubles = ReconcileResult(
          acceptedCount: (_doubles?.acceptedCount ?? 0) + result.acceptedCount,
          conflicts: [...?_doubles?.conflicts, ...result.conflicts],
        );
      }
      if (list.queuedCount == 0) _offline = false;
      _notify();
      return true;
    } on SessionEndedException {
      _endSession();
    } on ForbiddenException {
      _loseAccess();
    } on NoNetworkException {
      _goOffline();
    } on ServerSilentException {
      _goOffline();
    } catch (_) {
      // Refused: the scans stay on the phone and online checks stay guarded by
      // [OfflineController.isPending].
    }
    _notify();
    return false;
  }

  void _scheduleBeat() {
    _beatTimer?.cancel();
    if (_gone) return;
    _beatTimer = Timer(
      _offline ? timing.beatOffline : timing.beatOnline,
      () => unawaited(_beat()),
    );
  }

  Future<void> _beat() async {
    try {
      if (_inFlight) return;
      await list.noteTime();
      if (_offline) {
        await _tryToComeBack();
      } else {
        if (list.queuedCount > 0) await _sendWaiting();
        if (_offline || _closed) return;
        await _refreshCounts();
        if (_listDue) await _loadList();
      }
    } finally {
      if (!_closed) _scheduleBeat();
    }
  }

  Future<void> _tryToComeBack() async {
    if (!await _refreshCounts() || _gone) return;
    if (list.queuedCount > 0) {
      // The list keeps answering while the waiting scans go out.
      _noticeTimer?.cancel();
      _sending = list.queuedCount;
      _notify();
      var sent = true;
      for (var round = 0; sent && list.queuedCount > 0 && round < 3; round++) {
        sent = await _sendWaiting();
      }
      if (_gone) return;
      // The server's count includes them now.
      if (sent) await _refreshCounts();
      if (_gone) return;
      _noticeTimer = Timer(timing.backNotice, () {
        _sending = null;
        _notify();
      });
    }
    if (list.queuedCount > 0) return;
    _offline = false;
    _notify();
    await _loadList();
  }

  bool get _listDue {
    final at = _listLoadedAt;
    return !list.isReady ||
        at == null ||
        _clock().difference(at) >=
            (_chipsChanged ? timing.renewListAfterChip : timing.renewListAfter);
  }

  Future<bool> _loadList() async {
    var loaded = false;
    // A chip tied while the list is on its way is not on it yet.
    final changed = _chipsChanged;
    _chipsChanged = false;
    try {
      await list.prepareOffline();
      _listLoadedAt = _clock();
      loaded = true;
    } on NoNetworkException {
      if (list.isReady) _goOffline();
    } on SessionEndedException {
      _endSession();
    } on ForbiddenException {
      _loseAccess();
    } catch (_) {
      // Refused or unreadable: the list in hand stays; "more" says why.
    }
    if (!loaded && changed) _chipsChanged = true;
    _notify();
    return loaded;
  }

  Future<bool> _refreshCounts() async {
    try {
      final events = await api.events();
      for (final e in events) {
        if (e.id != event.id) continue;
        _serverUsed = e.ticketsUsed;
        _total = e.ticketsTotal;
        _admittedSince = list.queuedFirstEntries;
        _exits = e.exits;
        _reentry = e.reentry;
        _reentryBefore = e.reentryBefore;
        _reentryChangedAt = e.reentryChangedAt;
      }
      _notify();
      return true;
    } on NoNetworkException {
      if (list.isReady) _goOffline();
    } on SessionEndedException {
      _endSession();
    } on ForbiddenException {
      _loseAccess();
    } catch (_) {
      // Counts stay as they are.
    }
    return false;
  }

  void _notify() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    _chipTimer?.cancel();
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    _beatTimer?.cancel();
    _noticeTimer?.cancel();
    list.removeListener(_notify);
    super.dispose();
  }
}
