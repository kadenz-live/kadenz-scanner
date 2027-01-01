import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

import '../feedback/door_feedback.dart';
import '../l10n/app_localizations.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';

/// Ties a chip to the ticket [ticketId], which was just let in. The scanner
/// has to rest while the sheet is open.
Future<void> showChipSheet(
  BuildContext context, {
  required DoorMachine machine,
  required ChipReader reader,
  required DoorFeedback feedback,
  required String ticketId,
  ScanRequest? shown,
  bool replaces = false,
}) => _show<void>(
  context,
  ChipSheet(
    machine: machine,
    reader: reader,
    feedback: feedback,
    ticketId: ticketId,
    shown: shown,
    replaces: replaces,
  ),
);

/// Asks, then ends the chip [chipId]. True once it has ended.
Future<bool> showEndChipSheet(
  BuildContext context, {
  required DoorMachine machine,
  required String chipId,
  String? name,
}) async {
  var ended = false;
  await _show<void>(
    context,
    EndChipSheet(
      machine: machine,
      chipId: chipId,
      name: name,
      onEnded: () => ended = true,
    ),
  );
  return ended;
}

Future<T?> _show<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: KadenzBrand.card,
      isScrollControlled: true,
      // Dragging would close it in the middle of a request.
      enableDrag: false,
      builder: (_) => sheet,
    );

/// Opens the sheet of an iPhone for one chip.
Future<void> askForChip(AppLocalizations l, ChipReader reader) =>
    reader.ask(hint: l.chipHold, done: l.chipRead, unfit: l.chipNotFit);

/// Why ending a chip did not work; trying again is the next step.
String _endFailed(AppLocalizations l, ChipResult why) => switch (why) {
  ChipResult.noNetwork => l.searchNoNetwork,
  ChipResult.noAnswer => l.searchNoAnswer,
  _ => l.searchFailed,
};

enum _Phase {
  /// Waits for a chip.
  waiting,
  tying,

  /// The chip stands for another ticket: only a yes moves it.
  asking,
  tied,
  undoing,
  undone,

  /// Another chip would not help: the ticket is what is in the way.
  over,
}

class ChipSheet extends StatefulWidget {
  const ChipSheet({
    super.key,
    required this.machine,
    required this.reader,
    required this.feedback,
    required this.ticketId,
    this.shown,
    this.replaces = false,
  });

  final DoorMachine machine;
  final ChipReader reader;
  final DoorFeedback feedback;
  final String ticketId;

  /// The check that let the ticket in. Null where it was found by name.
  final ScanRequest? shown;

  /// Another chip stands for the ticket so far.
  final bool replaces;

  @override
  State<ChipSheet> createState() => _ChipSheetState();
}

class _ChipSheetState extends State<ChipSheet> {
  late final StreamSubscription<ChipTap> _taps;
  _Phase _phase = _Phase.waiting;
  ChipResult? _problem;

  /// The chip that was tied here.
  String? _chipId;

  /// The chip that stands for another ticket, while the question is open.
  ({String uid, String chipId})? _taken;

  /// Changes with every problem, so that the same one is announced again.
  int _said = 0;

  DoorMachine get _machine => widget.machine;

  bool get _busy => _phase == _Phase.tying || _phase == _Phase.undoing;

  @override
  void initState() {
    super.initState();
    _taps = widget.reader.taps.listen(_onTap);
    _machine.addListener(_onDoor);
    if (_machine.offline) {
      _problem = ChipResult.noNetwork;
    } else if (widget.reader.byButton) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
    }
  }

  @override
  void dispose() {
    _machine.removeListener(_onDoor);
    unawaited(_taps.cancel());
    super.dispose();
  }

  void _ask() {
    if (!mounted) return;
    unawaited(askForChip(AppLocalizations.of(context)!, widget.reader));
  }

  void _onDoor() {
    if (!mounted) return;
    // The scanner asks to sign in again.
    if (_machine.sessionEnded) {
      if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
      return;
    }
    if (_phase == _Phase.waiting &&
        _problem == ChipResult.noNetwork &&
        !_machine.offline) {
      setState(() => _problem = null);
    }
  }

  void _onTap(ChipTap tap) {
    if (!mounted || _phase != _Phase.waiting) return;
    switch (tap) {
      case ChipRead(:final uid):
        unawaited(_tie(uid));
      case ChipRefused():
        _fail(ChipResult.notFit);
    }
  }

  /// [from] is the chip's id where it is taken from another ticket first.
  Future<void> _tie(String uid, {String? from}) async {
    setState(() {
      _phase = _Phase.tying;
      _problem = null;
      _taken = null;
    });
    if (from != null) {
      final ended = await _machine.endChip(from);
      if (!mounted || _machine.sessionEnded) return;
      if (ended != ChipResult.done) {
        _fail(ended);
        return;
      }
    }
    final answer = await _machine.tieChip(
      widget.ticketId,
      uid,
      shown: widget.shown,
    );
    if (!mounted || _machine.sessionEnded) return;
    final chipId = answer.chipId;
    if (answer.result == ChipResult.taken && chipId != null) {
      unawaited(widget.feedback.play(Tone.open));
      setState(() {
        _phase = _Phase.asking;
        _taken = (uid: uid, chipId: chipId);
        _said++;
      });
      return;
    }
    if (answer.result != ChipResult.done) {
      _fail(answer.result);
      return;
    }
    unawaited(widget.feedback.play(Tone.yes));
    setState(() {
      _phase = _Phase.tied;
      _chipId = chipId;
    });
  }

  void _fail(ChipResult why) {
    unawaited(widget.feedback.play(Tone.open));
    setState(() {
      _problem = why;
      _said++;
      _phase = switch (why) {
        ChipResult.notFit ||
        ChipResult.taken ||
        ChipResult.noNetwork ||
        ChipResult.noAnswer ||
        ChipResult.done => _Phase.waiting,
        ChipResult.ticketOut ||
        ChipResult.notIn ||
        ChipResult.notShown ||
        ChipResult.failed => _Phase.over,
      };
    });
  }

  void _takeAnother() {
    setState(() {
      _phase = _Phase.waiting;
      _taken = null;
    });
    if (widget.reader.byButton) _ask();
  }

  Future<void> _undo() async {
    final chipId = _chipId;
    if (chipId == null || _busy) return;
    setState(() {
      _phase = _Phase.undoing;
      _problem = null;
    });
    final result = await _machine.endChip(chipId);
    if (!mounted) return;
    setState(() {
      if (result == ChipResult.done) {
        _phase = _Phase.undone;
      } else {
        _phase = _Phase.tied;
        _problem = result;
        _said++;
      }
    });
  }

  String _words(AppLocalizations l, ChipResult problem) {
    // Undoing failed: the chip is still tied, and the button still there.
    if (_phase == _Phase.tied) return _endFailed(l, problem);
    return switch (problem) {
      ChipResult.notFit => l.chipNotFit,
      ChipResult.taken => l.chipTaken,
      ChipResult.ticketOut => l.chipTicketOut,
      ChipResult.notIn => l.chipNotIn,
      ChipResult.notShown => l.chipNotShown,
      ChipResult.noNetwork => l.chipNoNetwork,
      ChipResult.noAnswer => l.chipNoAnswer,
      ChipResult.failed || ChipResult.done => l.chipFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final problem = _problem;
    final taken = _taken;
    final waiting = _phase == _Phase.waiting;
    final tied = _phase == _Phase.tied || _phase == _Phase.undoing;
    // Without a network nobody is told to hold anything.
    final hold = waiting && problem != ChipResult.noNetwork;
    void close() => unawaited(Navigator.maybePop(context));

    return _Sheet(
      busy: _busy,
      children: [
        if (tied)
          _Done(l.chipTied)
        else
          Headline(hold ? l.chipHold : l.chipTie, size: 34, live: hold),
        const SizedBox(height: 10),
        if (tied)
          Text(l.chipTiedHint, style: KadenzBrand.text(18))
        else if (hold && widget.replaces)
          Text(l.chipReplaces, style: KadenzBrand.text(18)),
        if (_busy) _Wait(_phase == _Phase.tying ? l.chipTying : l.loading),
        if (_phase == _Phase.undone) _Say(l.chipUndone),
        if (taken != null)
          _Say(l.chipTakenAsk, key: ValueKey('chip_say_$_said')),
        if (problem != null)
          _Say(
            _words(l, problem),
            key: ValueKey('chip_say_$_said'),
            problem: true,
          ),
        const SizedBox(height: 22),
        if (taken != null) ...[
          PrimaryButton(
            l.chipMove,
            onPressed: () => unawaited(_tie(taken.uid, from: taken.chipId)),
          ),
          const SizedBox(height: 4),
          LinkButton(l.chipOther, onPressed: _takeAnother),
        ] else if (waiting || _phase == _Phase.tying) ...[
          if (waiting && widget.reader.byButton) ...[
            PrimaryButton(l.chipScan, onPressed: _ask),
            const SizedBox(height: 4),
          ],
          LinkButton(l.cancel, onPressed: _busy ? null : close),
        ] else
          PrimaryButton(l.chipDone, onPressed: _busy ? null : close),
        if (tied) ...[
          const SizedBox(height: 4),
          LinkButton(
            l.chipUndo,
            onPressed: _busy ? null : () => unawaited(_undo()),
          ),
        ],
      ],
    );
  }
}

/// Ends the chip of a ticket: a question first, then what came of it.
class EndChipSheet extends StatefulWidget {
  const EndChipSheet({
    super.key,
    required this.machine,
    required this.chipId,
    required this.onEnded,
    this.name,
  });

  final DoorMachine machine;
  final String chipId;
  final VoidCallback onEnded;

  /// Whose ticket it is, for who may read it.
  final String? name;

  @override
  State<EndChipSheet> createState() => _EndChipSheetState();
}

class _EndChipSheetState extends State<EndChipSheet> {
  bool _busy = false;
  bool _ended = false;
  ChipResult? _problem;
  int _said = 0;

  Future<void> _end() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final result = await widget.machine.endChip(widget.chipId);
    if (!mounted) return;
    if (widget.machine.sessionEnded) {
      // The scanner asks to sign in again.
      Navigator.pop(context);
      return;
    }
    if (result == ChipResult.done) widget.onEnded();
    setState(() {
      _busy = false;
      _ended = result == ChipResult.done;
      _problem = _ended ? null : result;
      _said++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final name = widget.name;
    final problem = _problem;
    void close() => unawaited(Navigator.maybePop(context));

    return _Sheet(
      busy: _busy,
      children: _ended
          ? [
              _Done(l.chipEnded),
              const SizedBox(height: 10),
              Text(l.chipEndedHint, style: KadenzBrand.text(18)),
              const SizedBox(height: 22),
              PrimaryButton(l.chipDone, onPressed: close),
            ]
          : [
              Headline(
                name == null ? l.chipEndAsk : l.chipEndTitle(name),
                size: 34,
              ),
              const SizedBox(height: 10),
              Text(l.chipEndBody, style: KadenzBrand.text(18)),
              if (problem != null)
                _Say(
                  _endFailed(l, problem),
                  key: ValueKey('chip_say_$_said'),
                  problem: true,
                ),
              const SizedBox(height: 22),
              PrimaryButton(
                l.chipEnd,
                key: const ValueKey('chip_end_sure'),
                busy: _busy,
                onPressed: () => unawaited(_end()),
              ),
              const SizedBox(height: 4),
              LinkButton(l.cancel, onPressed: _busy ? null : close),
            ],
    );
  }
}

/// A sheet that stays while a request runs.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.busy, required this.children});

  final bool busy;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// What went well, with a check beside it.
class _Done extends StatelessWidget {
  const _Done(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SymbolIcon(Symbol.check, size: 44, color: KadenzBrand.yesGround),
      const SizedBox(width: 14),
      Expanded(child: Headline(text, size: 34, live: true)),
    ],
  );
}

class _Wait extends StatelessWidget {
  const _Wait(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const ExcludeSemantics(
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: _Say(text)),
    ],
  );
}

/// A line that is announced when it appears.
class _Say extends StatelessWidget {
  const _Say(this.text, {super.key, this.problem = false});

  final String text;
  final bool problem;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        text,
        style: KadenzBrand.text(
          18,
          weight: FontWeight.w600,
          color: problem ? KadenzBrand.problem : KadenzBrand.paper,
        ),
      ),
    ),
  );
}
