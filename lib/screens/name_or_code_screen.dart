import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

import '../feedback/door_feedback.dart';
import '../l10n/app_localizations.dart';
import '../models/door_search.dart';
import '../models/door_way.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../services/api_service.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';
import 'chip_sheet.dart';
import 'scanner_status_labels.dart';

/// The code if [input] is a whole one, however it was typed: `TIX-` or `PASS-`
/// and twelve characters, or the twelve alone, as page and paper of a pass
/// write them. Else null.
String? wholeCode(String input) {
  final typed = input.toUpperCase();
  final match = RegExp(
    r'^(TIX|PASS)?([A-Z0-9]{12})$',
  ).firstMatch(typed.replaceAll(RegExp(r'[\s\-–—]'), ''));
  if (match == null) return null;
  final prefix = match.group(1);
  // A prefix set apart is meant as one: half a code is not a whole one.
  final apart = RegExp(r'^\s*(TIX|PASS)[\s\-–—]').firstMatch(typed)?.group(1);
  if (apart != null && apart != prefix) return null;
  final body = match.group(2)!;
  return prefix == null ? body : '$prefix-$body';
}

enum _SearchProblem { noNetwork, noAnswer, failed }

/// For the guest without a code: by the name of who booked, or by the code.
///
/// Pops a whole code so that the scanner checks it like a scanned one.
class NameOrCodeScreen extends StatefulWidget {
  const NameOrCodeScreen({
    super.key,
    required this.machine,
    required this.feedback,
    this.chips,
    this.debounce = const Duration(milliseconds: 300),
  });

  final DoorMachine machine;
  final DoorFeedback feedback;

  /// For who was let in here and gets a chip.
  final ChipReader? chips;
  final Duration debounce;

  @override
  State<NameOrCodeScreen> createState() => _NameOrCodeScreenState();
}

class _NameOrCodeScreenState extends State<NameOrCodeScreen> {
  final _query = TextEditingController();
  Timer? _wait;
  int _asked = 0;

  DoorSearchResult? _result;
  _SearchProblem? _problem;
  bool _searching = false;

  /// What happened to a ticket on this screen.
  final Map<String, LetIn> _outcomes = {};
  final Set<String> _busy = {};
  Map<String, DateTime> _times = {};

  /// The ticket of each line that was let in here.
  final Map<String, String> _tickets = {};

  /// Chips ended here; the result of the search still names them.
  final Set<String> _endedChips = {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadTimes());
  }

  Future<void> _loadTimes() async {
    final times = await widget.machine.list.admissionTimes();
    if (mounted) setState(() => _times = times);
  }

  @override
  void dispose() {
    _wait?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _wait?.cancel();
    final asked = ++_asked;
    final term = value.trim();
    setState(() {
      _problem = null;
      if (term.length < 3) {
        _result = null;
        _searching = false;
      }
    });
    if (term.length < 3) return;
    _wait = Timer(widget.debounce, () => unawaited(_search(term, asked)));
  }

  Future<void> _search(String term, int asked) async {
    setState(() => _searching = true);
    DoorSearchResult? result;
    _SearchProblem? problem;
    try {
      result = await widget.machine.search(term);
    } on NoNetworkException {
      problem = _SearchProblem.noNetwork;
    } on ServerSilentException {
      problem = _SearchProblem.noAnswer;
    } on SessionEndedException {
      // The scanner asks to sign in again.
      if (mounted) Navigator.pop(context);
      return;
    } catch (_) {
      problem = _SearchProblem.failed;
    }
    // An answer to an older term is dropped.
    if (!mounted || asked != _asked) return;
    setState(() {
      _result = result;
      _problem = problem;
      _searching = false;
    });
  }

  /// The search key of the keyboard: a whole code is checked, a name searched
  /// at once.
  void _submit(String value) {
    final code = wholeCode(value);
    if (code != null) {
      Navigator.pop(context, code);
      return;
    }
    final term = value.trim();
    if (term.length < 3) return;
    _wait?.cancel();
    unawaited(_search(term, ++_asked));
  }

  Future<void> _letIn(DoorTicket ticket, {String? confirmName}) async {
    if (confirmName != null && !await _confirm(confirmName)) return;
    if (!mounted || !_busy.add(ticket.id)) return;
    setState(() {});
    final outcome = await widget.machine.letIn(ticket.id);
    await _done(ticket.id, outcome, ticket.id);
  }

  /// An invited guest without a ticket: one is made and let in.
  Future<void> _letInGuest(DoorGuest guest, int number) async {
    final key = 'guest:${guest.id}:$number';
    if (!await _confirm(guest.name)) return;
    if (!mounted || !_busy.add(key)) return;
    setState(() {});
    final answer = await widget.machine.admitGuest(guest.id, number);
    await _done(key, answer.outcome, answer.ticketId);
  }

  /// Out, or back in: answered like a scan, on the scanner. A guest's name is
  /// asked for, as when letting in.
  Future<void> _goes(
    DoorBooking booking,
    DoorTicket ticket,
    Direction way,
  ) async {
    final l = AppLocalizations.of(context)!;
    if (booking.isGuest) {
      final sure = way == Direction.leave
          ? await _confirm(
              booking.name,
              title: l.searchConfirmOutTitle(booking.name),
              action: l.searchLetOut,
            )
          : await _confirm(booking.name);
      if (!sure) return;
    }
    if (!mounted || !_busy.add(ticket.id)) return;
    setState(() {});
    final outcome = await widget.machine.scanByName(
      ticket.id,
      way,
      name: booking.name,
      number: ticket.number,
      guestOf: booking.guestOf,
    );
    _busy.remove(ticket.id);
    if (!mounted) return;
    if (outcome == LetIn.admitted) {
      Navigator.pop(context);
      return;
    }
    unawaited(widget.feedback.play(Tone.open));
    setState(() => _outcomes[ticket.id] = outcome);
  }

  /// The answer to a pass is as large as that to a scan: it is shown on the
  /// scanner.
  Future<void> _letInPass(DoorPassName name, DoorPass pass) async {
    final key = 'pass:${pass.id}';
    if (!await _confirm(name.name)) return;
    if (!mounted || !_busy.add(key)) return;
    setState(() {});
    final outcome = await widget.machine.admitPass(pass.id);
    _busy.remove(key);
    if (!mounted) return;
    if (outcome == LetIn.admitted) {
      Navigator.pop(context);
      return;
    }
    unawaited(widget.feedback.play(Tone.open));
    setState(() => _outcomes[key] = outcome);
  }

  Future<void> _done(String key, LetIn outcome, String? ticketId) async {
    _busy.remove(key);
    if (!mounted) return;
    final tone = switch (outcome) {
      LetIn.admitted => Tone.yes,
      LetIn.alreadyIn || LetIn.someoneFaster => Tone.already,
      _ => Tone.open,
    };
    unawaited(widget.feedback.play(tone));
    // The time first, so that the line is complete when it is announced.
    final times = await widget.machine.list.admissionTimes();
    if (!mounted) return;
    setState(() {
      // A guest's line has no ticket id of its own: its time goes by the line.
      final at = times[ticketId];
      _times = {...times, key: ?at};
      _outcomes[key] = outcome;
      if (ticketId != null) _tickets[key] = ticketId;
    });
  }

  Future<void> _endChip(DoorBooking booking, String chipId) async {
    final ended = await showEndChipSheet(
      context,
      machine: widget.machine,
      chipId: chipId,
      name: booking.name,
    );
    if (ended && mounted) setState(() => _endedChips.add(chipId));
  }

  /// One look at the name before a guest or a pass goes through.
  Future<bool> _confirm(String name, {String? title, String? action}) async {
    final l = AppLocalizations.of(context)!;
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: KadenzBrand.card,
        title: Text(
          title ?? l.searchConfirmTitle(name),
          style: KadenzBrand.text(22, weight: FontWeight.w600),
        ),
        content: Text(l.searchConfirmBody, style: KadenzBrand.text(17)),
        actions: [
          LinkButton(l.cancel, onPressed: () => Navigator.pop(context, false)),
          _DoorButton(
            key: const ValueKey('confirm_let_in'),
            label: action ?? l.searchLetIn,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final result = _result;
    final code = wholeCode(_query.text);
    final machine = widget.machine;
    // Backstage and at the pit tickets do not count.
    final passesOnly = machine.place != Place.door;
    final found = result == null
        ? 0
        : result.passes.length +
              (passesOnly ? 0 : result.bookings.length + result.guests.length);
    final problem = switch (_problem) {
      null => null,
      _SearchProblem.noNetwork => l.searchNoNetwork,
      _SearchProblem.noAnswer => l.searchNoAnswer,
      _SearchProblem.failed => l.searchFailed,
    };

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            BackLink(l.searchBack),
            const SizedBox(height: 4),
            PillField(
              label: l.scannerNameOrCode,
              showLabel: false,
              controller: _query,
              accent: true,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              onSubmitted: _submit,
              prefix: const Padding(
                padding: EdgeInsets.only(left: 18, right: 10),
                // The field would stretch the symbol to its own height.
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: SymbolIcon(
                    Symbol.search,
                    size: 22,
                    color: KadenzBrand.paper,
                  ),
                ),
              ),
              suffix: _query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l.searchClear,
                      onPressed: () {
                        _query.clear();
                        _changed('');
                      },
                      icon: const SymbolIcon(
                        Symbol.cross,
                        size: 16,
                        color: KadenzBrand.muted,
                      ),
                    ),
            ),
            if (_searching)
              LinearProgressIndicator(minHeight: 2, semanticsLabel: l.loading),
            if (code != null) ...[
              const SizedBox(height: 16),
              PrimaryButton(
                l.searchCheckCode,
                onPressed: () => Navigator.pop(context, code),
              ),
            ],
            if (problem != null)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    problem,
                    style: KadenzBrand.text(18, weight: FontWeight.w600),
                  ),
                ),
              )
            else if (result == null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  machine.offline && machine.list.typesCodes
                      ? l.searchOfflineCode
                      : l.searchHint,
                  style: KadenzBrand.text(16, color: KadenzBrand.soft),
                ),
              )
            else if (found == 0)
              ..._nobody(l, passesOnly)
            else ...[
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l.searchCount(found),
                    style: KadenzBrand.text(16, color: KadenzBrand.soft),
                  ),
                ),
              ),
              if (passesOnly)
                _note(l.searchPassesOnly)
              else ...[
                // Where the search says who is where, each button says its way.
                if (machine.showWays &&
                    machine.way == Direction.leave &&
                    !result.bookings.any(
                      (b) => b.tickets.any((t) => t.standing != null),
                    ))
                  _note(l.searchAtExit),
                for (final booking in result.bookings) _booking(l, booking),
                for (final guest in result.guests) _guest(l, guest),
              ],
              for (final name in result.passes) _passName(l, name),
              if (result.more)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    l.searchMore,
                    style: KadenzBrand.text(16, color: KadenzBrand.soft),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(text, style: KadenzBrand.text(17, weight: FontWeight.w600)),
  );

  List<Widget> _nobody(AppLocalizations l, bool passesOnly) => [
    const SizedBox(height: 30),
    Semantics(liveRegion: true, child: Headline(l.searchNobody, size: 34)),
    const SizedBox(height: 18),
    if (passesOnly)
      Text(
        l.searchPassesOnly,
        style: KadenzBrand.text(22, weight: FontWeight.w600),
      )
    else ...[
      Text(l.searchAsk, style: KadenzBrand.text(22, weight: FontWeight.w600)),
      const SizedBox(height: 12),
      Text(
        l.searchNobodyBody,
        style: KadenzBrand.text(17, color: KadenzBrand.soft),
      ),
    ],
  ];

  /// One name with what belongs to it.
  Widget _card(String name, List<String> lines, List<Widget> rows) => Container(
    padding: const EdgeInsets.only(top: 16, bottom: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: KadenzBrand.cardBorder)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Headline(name, size: 32),
        for (final line in lines)
          Text(line, style: KadenzBrand.text(16, color: KadenzBrand.soft)),
        ...rows,
      ],
    ),
  );

  Widget _booking(AppLocalizations l, DoorBooking booking) => _card(
    booking.name,
    [
      if (booking.guestOf case final host?) l.resultGuestOf(host),
      if (booking.companion) l.searchCompanion,
    ],
    [
      for (final ticket in booking.tickets) ...[
        _row(
          l,
          key: ticket.id,
          name: booking.name,
          label: l.resultTicketNumber(ticket.number),
          spoken: l.searchLetInLabel(booking.name, ticket.number),
          admitted: ticket.standing == null && ticket.admitted,
          standing: ticket.standing,
          onLetIn: ticket.standing == Inside.out
              ? () => _goes(booking, ticket, Direction.enter)
              : () => _letIn(
                  ticket,
                  confirmName: booking.isGuest ? booking.name : null,
                ),
          onLetOut: ticket.standing == Inside.inside && widget.machine.canGoOut
              ? () => _goes(booking, ticket, Direction.leave)
              : null,
          spokenOut: l.searchLetOutLabel(booking.name, ticket.number),
        ),
        if (ticket.chipId case final chipId? when !_endedChips.contains(chipId))
          _quiet(
            key: 'chip_end_${ticket.id}',
            label: l.chipEnd,
            spoken: l.chipEndLabel(booking.name, ticket.number),
            onTap: () => _endChip(booking, chipId),
          ),
      ],
    ],
  );

  /// A link about the chip of one line.
  Widget _quiet({
    required String key,
    required String label,
    required String spoken,
    required Future<void> Function() onTap,
  }) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      onTap: () => unawaited(onTap()),
      child: LinkButton(
        label,
        key: ValueKey(key),
        onPressed: () => unawaited(onTap()),
      ),
    ),
  );

  Widget _guest(AppLocalizations l, DoorGuest guest) => _card(
    guest.name,
    [if (guest.guestOf case final host?) l.resultGuestOf(host)],
    [
      for (final number in guest.openNumbers)
        _row(
          l,
          key: 'guest:${guest.id}:$number',
          name: guest.name,
          label: number == 0 ? l.searchGuest : l.searchCompanionNumber(number),
          spoken: l.searchNameLetInLabel(guest.name),
          onLetIn: () => _letInGuest(guest, number),
        ),
    ],
  );

  Widget _passName(AppLocalizations l, DoorPassName name) {
    final kind = PassInfo(kind: name.kind).kindWord(l);
    return _card(
      name.name,
      [
        [
          kind,
          if (name.act case final act? when act.isNotEmpty) act,
        ].join(', '),
      ],
      [
        for (final pass in name.passes)
          _row(
            l,
            key: 'pass:${pass.id}',
            name: name.name,
            label: pass.number == 0
                ? l.searchPass
                : l.searchCompanionNumber(pass.number),
            spoken: l.searchNameLetInLabel(name.name),
            onLetIn: () => _letInPass(name, pass),
          ),
      ],
    );
  }

  Widget _row(
    AppLocalizations l, {
    required String key,
    required String name,
    required String label,
    required String spoken,
    required Future<void> Function() onLetIn,
    bool admitted = false,
    Inside? standing,
    Future<void> Function()? onLetOut,
    String? spokenOut,
  }) {
    final outcome = _outcomes[key];
    // Where the server says where somebody is, that counts. Only for one it
    // has not seen yet does this phone know better.
    final known = standing == Inside.inside || standing == Inside.out;
    final inside =
        !known &&
        (admitted ||
            outcome == LetIn.admitted ||
            outcome == LetIn.alreadyIn ||
            outcome == LetIn.someoneFaster ||
            widget.machine.list.hasAdmitted(key));
    // The server says only that somebody was let in; the time is known if it
    // was this phone. Where one can go out again, "in" would say too much.
    final at = _times[key];
    final leaving = widget.machine.countsExits;
    final time = at == null ? null : clockTime(at, l.localeName);
    final failure = switch (outcome) {
      LetIn.noNetwork => l.searchNoNetwork,
      LetIn.noAnswer => l.searchNoAnswer,
      LetIn.otherDay => l.searchOtherDay,
      LetIn.gone => l.searchGone,
      LetIn.failed => l.searchFailed,
      LetIn.used => l.searchUsed,
      LetIn.ended => l.searchEnded,
      LetIn.paused => l.searchPaused,
      _ => null,
    };
    final chips = widget.chips;
    final ticketId = _tickets[key];
    final tie =
        chips != null &&
            ticketId != null &&
            outcome == LetIn.admitted &&
            widget.machine.readsChips
        ? () => showChipSheet(
            context,
            machine: widget.machine,
            reader: chips,
            feedback: widget.feedback,
            ticketId: ticketId,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                // Together, so that the states of one name line up.
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style: KadenzBrand.text(18, weight: FontWeight.w600),
                    ),
                    if (standing != null &&
                        !inside &&
                        outcome != LetIn.admitted &&
                        outcome != LetIn.someoneFaster)
                      Text(
                        switch (standing) {
                          Inside.before => l.searchWhereBefore,
                          Inside.inside => l.searchWhereIn,
                          Inside.out => l.searchWhereOut,
                        },
                        style: KadenzBrand.text(
                          16,
                          weight: FontWeight.w600,
                          color: standing == Inside.inside
                              ? KadenzBrand.alreadyGround
                              : KadenzBrand.soft,
                        ),
                      ),
                  ],
                ),
                if (outcome == LetIn.someoneFaster)
                  _LetInResult(
                    verdict: Verdict.alreadyIn,
                    text: [
                      Verdict.alreadyIn.label(l),
                      if (time != null) l.resultSince(time),
                    ].join('\n'),
                  )
                else if (outcome == LetIn.admitted)
                  _LetInResult(
                    verdict: Verdict.yes,
                    text: time == null || leaving
                        ? Verdict.yes.label(l)
                        : l.searchAdmitted(time),
                  )
                else if (inside)
                  Semantics(
                    liveRegion: outcome != null,
                    child: Text(
                      leaving
                          ? time == null
                                ? l.searchWasIn
                                : l.searchWasInAt(time)
                          : time == null
                          ? l.searchIn
                          : l.searchInSince(time),
                      style: KadenzBrand.text(
                        16,
                        weight: FontWeight.w600,
                        color: KadenzBrand.alreadyGround,
                      ),
                    ),
                  )
                else if (standing != Inside.inside)
                  _action(
                    key: 'let_in_$key',
                    label: l.searchLetIn,
                    spoken: spoken,
                    busy: _busy.contains(key),
                    onTap: onLetIn,
                  )
                else if (onLetOut != null)
                  _action(
                    key: 'let_out_$key',
                    label: l.searchLetOut,
                    spoken: spokenOut!,
                    busy: _busy.contains(key),
                    onTap: onLetOut,
                  ),
              ],
            ),
          ),
          if (failure != null)
            Semantics(
              liveRegion: true,
              child: Text(
                failure,
                style: KadenzBrand.text(
                  16,
                  weight: FontWeight.w600,
                  color: KadenzBrand.problem,
                ),
              ),
            ),
          if (tie != null)
            _quiet(
              key: 'chip_tie_$key',
              label: l.chipTie,
              spoken: l.chipTieLabel(name),
              onTap: tie,
            ),
        ],
      ),
    );
  }
}

Widget _action({
  required String key,
  required String label,
  required String spoken,
  required bool busy,
  required Future<void> Function() onTap,
}) => Semantics(
  button: true,
  label: spoken,
  excludeSemantics: true,
  onTap: () => unawaited(onTap()),
  child: _DoorButton(
    key: ValueKey(key),
    label: label,
    onPressed: busy ? null : () => unawaited(onTap()),
  ),
);

class _DoorButton extends StatelessWidget {
  const _DoorButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FocusRing(
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: KadenzBrand.paper,
        foregroundColor: KadenzBrand.onPaper,
        disabledBackgroundColor: KadenzBrand.muted,
        disabledForegroundColor: KadenzBrand.onPaper,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        textStyle: KadenzBrand.text(17, weight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      child: Text(label),
    ),
  );
}

/// What came of "let in": colour and symbol as on the answer screen.
class _LetInResult extends StatelessWidget {
  const _LetInResult({required this.verdict, required this.text});

  final Verdict verdict;
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SymbolIcon(verdict.symbol, size: 24, color: verdict.ground),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: KadenzBrand.text(
              18,
              weight: FontWeight.w600,
              color: verdict.ground,
            ),
          ),
        ),
      ],
    ),
  );
}
