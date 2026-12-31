/// The scanning state machine of one door. No widgets: the screen feeds it
/// codes and draws its [DoorState].
///
/// The rules it keeps:
///
/// * A code that stays in view counts once.
/// * A check that got no answer is repeated while the code is still in view.
///   If the server then says "already used" for exactly that attempt, the
///   answer is yes: it was this phone that let the ticket in.
/// * A ticket this phone has let in is never a second yes.
/// * Once the server says this account may not work this door, the list goes
///   and the door closes.
/// * Scans waiting on this phone are sent before the server is asked again.
/// * The list for no network loads by itself, renews itself and takes over by
///   itself. A code it does not have is "not in the list", never "no ticket".
/// * No answer is ever turned into a verdict on a guest.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/door_search.dart';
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
    required this.key,
    this.retrying = false,
    this.held = false,
  });

  final Outcome outcome;

  /// Changes with every new answer: the cue to play sound and vibration.
  final int serial;

  /// The code or typed text that was checked.
  final String key;

  /// The app is still asking by itself.
  final bool retrying;

  /// Stays on screen until it is closed or the next code is read.
  final bool held;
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
}

@immutable
class DoorTiming {
  const DoorTiming({
    this.inView = const Duration(seconds: 3),
    this.yesFor = const Duration(seconds: 2),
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
  });

  /// A code seen again within this time is the same showing.
  final Duration inView;
  final Duration yesFor;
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
}

class _Request {
  const _Request(this.value, {this.typed = false});
  final String value;
  final bool typed;
}

/// An online check that got no answer, in server time.
class _Attempt {
  const _Attempt(this.from, this.to);
  final DateTime from;
  final DateTime to;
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
       _total = event.ticketsTotal {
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

  final Map<String, DateTime> _seen = <String, DateTime>{};
  final Map<String, List<_Attempt>> _unanswered = <String, List<_Attempt>>{};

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
  int get inside => _serverUsed + _admittedSince;
  int get total => _total;

  /// Restores the stored list, sends what waits, loads a fresh list and starts
  /// the heartbeat.
  Future<void> open() async {
    _restored = list.restore();
    await _restored;
    if (_gone) return;
    if (list.queuedCount > 0) {
      _admittedSince = list.queuedCount;
      await _sendWaiting();
    }
    if (_closed) return;
    await _loadList();
    if (_closed) return;
    await _refreshCounts();
    if (!_closed) _scheduleBeat();
  }

  /// A scan source reports [payload]: the camera today, any [Stream] of codes.
  /// The same code reported again while it stays in view changes nothing.
  void see(String payload) {
    if (_closed || _paused || payload.isEmpty) return;
    final now = _clock();
    final last = _seen[payload];
    if (last != null && now.difference(last) < timing.inView) {
      _seen[payload] = now;
      return;
    }
    // Not recorded: it is picked up again once the running check is done.
    if (_inFlight) return;
    final answeredAt = _answeredAt;
    if (screenReader &&
        _state is Answered &&
        answeredAt != null &&
        now.difference(answeredAt) < timing.readFor) {
      return;
    }
    _seen
      ..removeWhere((_, at) => now.difference(at) >= timing.inView)
      ..[payload] = now;
    unawaited(_check(_Request(payload), 1));
  }

  /// A whole `TIX-…` code typed by hand.
  Future<void> typed(String code) async {
    if (_closed || _inFlight) return;
    await _check(_Request(code, typed: true), 1);
  }

  Future<DoorSearchResult> search(String query) async {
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

  /// Lets one free place in by name. Repeating it after a lost answer is safe.
  Future<LetIn> letIn(String doorCodeId) async {
    await _restored;
    if (_closed) return LetIn.failed;
    if (list.hasAdmitted(doorCodeId)) return LetIn.alreadyIn;
    // Apart from scanned codes, which cannot start like this.
    final key = 'let-in:$doorCodeId';
    final startedAt = _clock();
    final ({bool alreadyIn, DateTime? lastIn}) answer;
    try {
      answer = await api.letIn(event.id, doorCodeId);
    } on NoNetworkException {
      _remember(key, startedAt);
      if (list.isReady) _goOffline();
      return LetIn.noNetwork;
    } on ServerSilentException catch (e) {
      if (e.statusCode != 429) _remember(key, startedAt);
      return LetIn.noAnswer;
    } on SessionEndedException {
      _endSession();
      return LetIn.failed;
    } on ForbiddenException {
      _loseAccess();
      return LetIn.failed;
    } on UnexpectedAnswerException catch (e) {
      if (e.code == 'door_closed') return LetIn.otherDay;
      return e.statusCode == 404 ? LetIn.gone : LetIn.failed;
    } on ApiException {
      return LetIn.failed;
    }
    final attempts = _takeAttempts(key);
    if (answer.alreadyIn && !_wasOurs(attempts, answer.lastIn)) {
      history.push(Verdict.alreadyIn, _clock());
      _notify();
      await list.recordAdmission(doorCodeId, answer.lastIn);
      return LetIn.someoneFaster;
    }
    _admittedSince++;
    history.push(Verdict.yes, _clock());
    _notify();
    await list.recordAdmission(doorCodeId, list.now());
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
        key: current.key,
        retrying: current.retrying,
        held: true,
      ),
    );
  }

  /// No codes are read while another screen covers the camera.
  void pause() {
    _paused = true;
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

  Future<void> _check(_Request request, int attempt) async {
    _inFlight = true;
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    if (attempt == 1) _show(const Checking());
    try {
      await _restored;
      // The server has to know what this phone already let in.
      if (!_offline && list.queuedCount > 0) {
        await _sendWaiting().timeout(
          timing.sendBeforeCheck,
          onTimeout: () {
            _goOffline();
            return false;
          },
        );
      }
      if (_closed) return;
      if (_offline && list.isReady) {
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
    }
  }

  Future<void> _checkOnline(_Request request, int attempt) async {
    final startedAt = _clock();
    final ValidationResult result;
    try {
      result = request.typed
          ? await api.validateByCode(eventId: event.id, code: request.value)
          : await api.validate(payload: request.value, eventId: event.id);
    } on NoNetworkException {
      _remember(request.value, startedAt);
      _goOffline();
      if (list.isReady) {
        await _checkWithList(request);
      } else {
        _failed(request, attempt, Reason.noList);
      }
      return;
    } on ServerSilentException catch (e) {
      // "Too many requests" is an answer: nothing was checked.
      if (e.statusCode != 429) _remember(request.value, startedAt);
      if (attempt < timing.attemptsBeforeList ||
          !list.isReady ||
          request.typed) {
        _failed(request, attempt, Reason.serverSilent);
        return;
      }
      _goOffline();
      if (_stillThere(request)) {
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
    if (!_gone) await _answerOnline(request, result);
  }

  Future<void> _answerOnline(_Request request, ValidationResult result) async {
    if (list.queuedCount == 0) _offline = false;
    final attempts = _takeAttempts(request.value);
    final status = result.scanStatus;
    final id = result.ticketId;

    if (result.ok && status == ScanStatus.ok) {
      // Let in on this phone before, whatever the server knows of it.
      if (id != null && list.hasAdmitted(id)) {
        final since = (await list.admissionTimes())[id];
        _answer(request, _withTicket(Verdict.alreadyIn, result, since: since));
        return;
      }
      await _admit(request, result);
    } else if (status == ScanStatus.alreadyUsed &&
        !(id != null && list.hasAdmitted(id)) &&
        _wasOurs(attempts, result.checkedInAt)) {
      await _admit(request, result);
    } else {
      _answer(request, _refusal(request, result));
    }
  }

  Future<void> _admit(_Request request, ValidationResult result) async {
    _admittedSince++;
    _answer(request, _withTicket(Verdict.yes, result));
    final id = result.ticketId;
    if (id != null) await list.recordAdmission(id, list.now());
  }

  Outcome _withTicket(
    Verdict verdict,
    ValidationResult result, {
    DateTime? since,
  }) => Outcome(
    verdict,
    holderName: result.holderName.isEmpty ? null : result.holderName,
    number: result.number,
    ticketType: result.ticketTypeName.isEmpty ? null : result.ticketTypeName,
    guestOf: result.guestOf,
    since: verdict == Verdict.alreadyIn ? since ?? result.checkedInAt : null,
  );

  Outcome _refusal(_Request request, ValidationResult result) {
    final noTicket = Outcome(
      Verdict.noTicket,
      reason: request.typed ? Reason.typedUnknown : Reason.none,
    );
    Outcome notValid(Reason reason) =>
        Outcome(Verdict.notValid, reason: reason);
    return switch (result.scanStatus) {
      ScanStatus.alreadyUsed => _withTicket(Verdict.alreadyIn, result),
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
      // `ok` without `ok: true` is as unreadable as a status from the future.
      ScanStatus.ok || ScanStatus.unrecognised => const Outcome(
        Verdict.notChecked,
        reason: Reason.unknownAnswer,
      ),
    };
  }

  Future<void> _checkWithList(_Request request) async {
    if (request.typed) {
      _answer(
        request,
        const Outcome(Verdict.notChecked, reason: Reason.codeNeedsNetwork),
      );
      return;
    }
    _dropOldAttempts();
    final result = await list.validateOffline(
      request.value,
      attemptedAt: _unanswered[request.value]?.first.from,
    );
    if (_accessLost) return;
    final at = list.manifestGeneratedAt;
    final Outcome outcome;
    switch (result.status) {
      case 'ok':
        _admittedSince++;
        _unanswered.remove(request.value);
        outcome = Outcome(Verdict.yes, listAt: at);
      case 'already_used':
        _unanswered.remove(request.value);
        outcome = Outcome(
          Verdict.alreadyIn,
          since: result.checkedInAt,
          listAt: at,
        );
      case 'void':
        outcome = Outcome(
          Verdict.notValid,
          reason: Reason.listInvalid,
          listAt: at,
        );
      case 'not_found':
        outcome = Outcome(Verdict.notInList, listAt: at);
      case 'unreadable':
        outcome = const Outcome(
          Verdict.notChecked,
          reason: Reason.unknownAnswer,
        );
      case 'manifest_stale':
        outcome = const Outcome(Verdict.notChecked, reason: Reason.listTooOld);
      default:
        outcome = const Outcome(Verdict.notChecked, reason: Reason.noList);
    }
    _answer(request, outcome);
  }

  void _failed(_Request request, int attempt, Reason reason) {
    final retry = !request.typed && !_paused;
    _answer(
      request,
      Outcome(Verdict.notChecked, reason: reason),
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

  bool _stillThere(_Request request) {
    final last = _seen[request.value];
    return last != null && _clock().difference(last) < timing.inView;
  }

  DateTime _serverTime(DateTime phone) => phone.toUtc().add(api.serverOffset);

  /// Each attempt keeps its own times: a repeat does not stretch an earlier
  /// one.
  void _remember(String key, DateTime startedAt) {
    _dropOldAttempts();
    (_unanswered[key] ??= []).add(
      _Attempt(_serverTime(startedAt), _serverTime(_clock())),
    );
  }

  void _dropOldAttempts() {
    final now = _serverTime(_clock());
    _unanswered.removeWhere((_, attempts) {
      attempts.removeWhere((a) => now.difference(a.to) > timing.keepAttempt);
      return attempts.isEmpty;
    });
  }

  /// The unanswered attempts for [key], once: one admission gives one yes.
  List<_Attempt> _takeAttempts(String key) {
    _dropOldAttempts();
    return _unanswered.remove(key) ?? const [];
  }

  bool _wasOurs(List<_Attempt> attempts, DateTime? checkedInAt) =>
      checkedInAt != null &&
      attempts.any(
        (a) =>
            checkedInAt.isAfter(
              a.from.subtract(OfflineController.ownAttemptBefore),
            ) &&
            checkedInAt.isBefore(a.to.add(OfflineController.ownAttemptAfter)),
      );

  void _answer(_Request request, Outcome outcome, {bool retrying = false}) {
    if (_gone || _accessLost) return;
    final current = _state;
    final repeat =
        current is Answered &&
        current.retrying &&
        current.key == request.value &&
        current.outcome.verdict == outcome.verdict &&
        current.outcome.reason == outcome.reason;
    if (!repeat) {
      history.push(outcome.verdict, _clock());
      _answeredAt = _clock();
    }
    final held = screenReader || (repeat && current.held);
    _clearTimer?.cancel();
    _show(
      Answered(
        outcome,
        serial: repeat ? current.serial : ++_serial,
        key: request.value,
        retrying: retrying,
        held: held,
      ),
    );
    if (!retrying && !held) _clearLater(outcome.verdict);
  }

  /// Stops asking; the answer on screen clears like any other.
  void _settle() {
    final current = _state;
    if (current is! Answered || !current.retrying) return;
    _show(
      Answered(
        current.outcome,
        serial: current.serial,
        key: current.key,
        held: current.held,
      ),
    );
    if (!current.held) _clearLater(current.outcome.verdict);
  }

  void _clearLater(Verdict verdict) {
    _clearTimer?.cancel();
    _clearTimer = Timer(
      verdict == Verdict.yes ? timing.yesFor : timing.otherFor,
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
        _clock().difference(at) >= timing.renewListAfter;
  }

  Future<bool> _loadList() async {
    var loaded = false;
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
        _admittedSince = list.queuedCount;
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
    _clearTimer?.cancel();
    _retryTimer?.cancel();
    _beatTimer?.cancel();
    _noticeTimer?.cancel();
    list.removeListener(_notify);
    super.dispose();
  }
}
