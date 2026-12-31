import 'dart:async';

import 'package:flutter/material.dart';

import '../feedback/door_feedback.dart';
import '../l10n/app_localizations.dart';
import '../models/door_search.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../services/api_service.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';
import 'scanner_status_labels.dart';

/// `TIX-XXXXXXXXXXXX` if [input] is a whole code, however it was typed.
String? wholeTicketCode(String input) {
  var code = input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  if (code.startsWith('TIX')) code = code.substring(3);
  return RegExp(r'^[A-Z0-9]{12}$').hasMatch(code) ? 'TIX-$code' : null;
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
    this.debounce = const Duration(milliseconds: 300),
  });

  final DoorMachine machine;
  final DoorFeedback feedback;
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

  Future<void> _letIn(DoorTicket ticket) async {
    if (!_busy.add(ticket.id)) return;
    setState(() {});
    final outcome = await widget.machine.letIn(ticket.id);
    _busy.remove(ticket.id);
    if (!mounted) return;
    if (outcome == LetIn.admitted) unawaited(widget.feedback.play(Tone.yes));
    if (outcome == LetIn.alreadyIn || outcome == LetIn.someoneFaster) {
      unawaited(widget.feedback.play(Tone.already));
    }
    setState(() => _outcomes[ticket.id] = outcome);
    await _loadTimes();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final result = _result;
    final code = wholeTicketCode(_query.text);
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
            if (_searching) const LinearProgressIndicator(minHeight: 2),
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
                  l.searchHint,
                  style: KadenzBrand.text(16, color: KadenzBrand.soft),
                ),
              )
            else if (result.bookings.isEmpty)
              ..._nobody(l)
            else ...[
              for (final booking in result.bookings) _booking(l, booking),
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

  List<Widget> _nobody(AppLocalizations l) => [
    const SizedBox(height: 30),
    Semantics(liveRegion: true, child: Headline(l.searchNobody, size: 34)),
    const SizedBox(height: 18),
    Text(l.searchAsk, style: KadenzBrand.text(22, weight: FontWeight.w600)),
    const SizedBox(height: 12),
    Text(
      l.searchNobodyBody,
      style: KadenzBrand.text(17, color: KadenzBrand.soft),
    ),
  ];

  Widget _booking(AppLocalizations l, DoorBooking booking) => Container(
    padding: const EdgeInsets.only(top: 16, bottom: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: KadenzBrand.cardBorder)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Headline(booking.name, size: 32),
        for (final ticket in booking.tickets) _ticket(l, booking, ticket),
      ],
    ),
  );

  Widget _ticket(AppLocalizations l, DoorBooking booking, DoorTicket ticket) {
    final outcome = _outcomes[ticket.id];
    final inside =
        ticket.admitted ||
        outcome == LetIn.admitted ||
        outcome == LetIn.alreadyIn ||
        outcome == LetIn.someoneFaster ||
        widget.machine.list.hasAdmitted(ticket.id);
    // The server says only that somebody is in; the time is known if it was
    // this phone.
    final at = _times[ticket.id];
    final failure = switch (outcome) {
      LetIn.noNetwork => l.searchNoNetwork,
      LetIn.noAnswer => l.searchNoAnswer,
      LetIn.otherDay => l.searchOtherDay,
      LetIn.gone => l.searchGone,
      LetIn.failed => l.searchFailed,
      _ => null,
    };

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
                Text(
                  l.resultTicketNumber(ticket.number),
                  style: KadenzBrand.text(18, weight: FontWeight.w600),
                ),
                if (outcome == LetIn.someoneFaster)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      [
                        Verdict.alreadyIn.label(l),
                        if (at != null)
                          l.resultSince(clockTime(at, l.localeName)),
                      ].join('\n'),
                      style: KadenzBrand.text(
                        18,
                        weight: FontWeight.w600,
                        color: KadenzBrand.alreadyGround,
                      ),
                    ),
                  )
                else if (inside)
                  Semantics(
                    liveRegion: outcome != null,
                    child: Text(
                      at == null
                          ? l.searchIn
                          : l.searchInSince(clockTime(at, l.localeName)),
                      style: KadenzBrand.text(
                        16,
                        weight: FontWeight.w600,
                        color: KadenzBrand.alreadyGround,
                      ),
                    ),
                  )
                else
                  Semantics(
                    button: true,
                    label: l.searchLetInLabel(booking.name, ticket.number),
                    excludeSemantics: true,
                    onTap: () => unawaited(_letIn(ticket)),
                    child: FilledButton(
                      onPressed: _busy.contains(ticket.id)
                          ? null
                          : () => unawaited(_letIn(ticket)),
                      style: FilledButton.styleFrom(
                        backgroundColor: KadenzBrand.paper,
                        foregroundColor: KadenzBrand.onPaper,
                        disabledBackgroundColor: KadenzBrand.muted,
                        disabledForegroundColor: KadenzBrand.onPaper,
                        minimumSize: const Size(64, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        textStyle: KadenzBrand.text(
                          17,
                          weight: FontWeight.w600,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(l.searchLetIn),
                    ),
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
                  color: const Color(0xFFFFB4AB),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
