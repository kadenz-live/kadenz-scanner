import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/door_way.dart';
import '../scanning/verdict.dart';
import '../theme/brand.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';
import 'scanner_status_labels.dart';

/// The answer: one colour, one large word, one symbol, and below it what the
/// person at the door says or does. It fills everything above the camera strip.
class ResultView extends StatefulWidget {
  const ResultView({
    super.key,
    required this.outcome,
    required this.eventTitle,
    required this.now,
    this.retrying = false,
    this.again = false,
    this.serial = 0,
    this.onTap,
    this.onAction,
    this.onTieChip,
    this.onEndChip,
  });

  final Outcome outcome;
  final String eventTitle;
  final DateTime now;
  final bool retrying;

  /// The same ticket was read once more while this answer stood.
  final bool again;

  /// A new number is a new announcement, also for the same words again.
  final int serial;

  /// Holds or closes the answer.
  final VoidCallback? onTap;

  /// The button of an answer that has one.
  final VoidCallback? onAction;

  /// Set where a chip can be tied to the ticket that was let in.
  final VoidCallback? onTieChip;

  /// Set where a chip stands for the ticket.
  final VoidCallback? onEndChip;

  /// Below this height the answer is set tighter, so that the word and the
  /// name still show: a phone held sideways.
  static const double shortPanel = 320;

  @override
  State<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends State<ResultView> {
  final ScrollController _scroll = ScrollController();

  Outcome get outcome => widget.outcome;

  @override
  void didUpdateWidget(ResultView old) {
    super.didUpdateWidget(old);
    // Every new answer is read from its top.
    if (old.serial != widget.serial && _scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final verdict = outcome.verdict;
    final ink = verdict.ink;
    final text = OutcomeText.of(
      l,
      outcome,
      eventTitle: widget.eventTitle,
      now: widget.now,
      retrying: widget.retrying,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final scale = scaler.scale(16) / 16;
    final light = verdict.ground.computeLuminance() > 0.4;

    final since = outcome.since == null
        ? null
        : l.resultSince(clockTime(outcome.since!, l.localeName));
    final pass = outcome.pass;
    // A yes to a pass looks unlike a visitor's: kind, name and three fields.
    final passYes = verdict == Verdict.yes && pass != null;
    final visitorYes = verdict == Verdict.yes && pass == null;
    final announcement = [
      // First: heard after the word it would pass for a second answer.
      if (widget.again) l.resultSameAgain,
      verdict.label(l),
      if (outcome.reason == Reason.back) l.resultBack,
      ?since,
      if (passYes) ...[
        pass.kindWord(l),
        ?pass.nameLine(l),
        ?pass.from,
        ...pass.placesSpoken(l),
      ],
      if (visitorYes) ?outcome.holderName,
      if (visitorYes && outcome.number != null)
        l.resultTicketNumber(outcome.number!),
      if (visitorYes) ?outcome.ticketType,
      if (outcome.guestOf case final host?) l.resultGuestOf(host),
      ?text.name,
      ?text.detail,
      ?text.say,
      ?text.note,
    ].join('. ').replaceAll('..', '.');

    final panel = AnnotatedRegion<SystemUiOverlayStyle>(
      value: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Semantics(
        key: ValueKey('announcement_${widget.serial}'),
        container: true,
        liveRegion: true,
        label: announcement,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: widget.onTap,
          child: ColoredBox(
            color: verdict.ground,
            child: ExcludeSemantics(
              child: SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, box) {
                    const padding = EdgeInsets.fromLTRB(24, 14, 24, 20);
                    final height = box.maxHeight;
                    final width = box.maxWidth - padding.horizontal;
                    // The bar shows only where large text makes the answer
                    // taller than its panel.
                    return RawScrollbar(
                      thumbVisibility: true,
                      thumbColor: ink,
                      thickness: 5,
                      controller: _scroll,
                      child: SingleChildScrollView(
                        controller: _scroll,
                        padding: padding,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(
                              0,
                              box.maxHeight - padding.vertical,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // On top, where it shows without scrolling
                                  // also with large text.
                                  if (widget.again)
                                    _againLine(l, ink, width, scaler),
                                  if (passYes)
                                    ..._passTop(
                                      l,
                                      pass,
                                      ink,
                                      width,
                                      height,
                                      scale,
                                    )
                                  else if (visitorYes)
                                    ..._yesTop(l, ink, width, height, scale)
                                  else
                                    ..._otherTop(
                                      l,
                                      ink,
                                      width,
                                      height,
                                      scaler,
                                      since,
                                      text,
                                    ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: passYes
                                    ? _passBottom(l, pass, width, scale, text)
                                    : visitorYes
                                    ? _yesBottom(l, ink, text)
                                    : _say(ink, text),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final quiet = [
      for (final (label, onPressed) in [
        (l.chipTie, widget.onTieChip),
        (l.chipEnd, widget.onEndChip),
      ])
        if (onPressed != null)
          _ActionButton(
            label: label,
            ground: verdict.ground,
            ink: ink,
            quiet: true,
            onPressed: onPressed,
          ),
    ];
    final main = switch (outcome.action) {
      null => null,
      final action => _ActionButton(
        label: switch (action) {
          AnswerAction.goesOut => l.actionGoesOut,
          AnswerAction.comeInAnyway => l.actionComeInAnyway,
        },
        ground: verdict.ground,
        ink: ink,
        onPressed: widget.onAction,
      ),
    };
    if (main == null && quiet.isEmpty) return panel;
    // Sideways everything shares one line, or the answer had no room left.
    final sideways = MediaQuery.sizeOf(context).height < 500;
    final rows = [
      if (sideways)
        [?main, ...quiet]
      else ...[
        if (main != null) [main],
        if (scale > 1.15)
          for (final button in quiet) [button]
        else if (quiet.isNotEmpty)
          quiet,
      ],
    ];
    // Below the answer, outside its one sentence, so that it can be reached.
    return ColoredBox(
      color: verdict.ground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: panel),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, row) in rows.indexed) ...[
                  if (index > 0) const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final (index, button) in row.indexed) ...[
                        if (index > 0) const SizedBox(width: 10),
                        Expanded(child: button),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The large words shrink a little as the small ones grow, so that both stay
  /// on the screen.
  double _wordSize(double base, double scale) =>
      base / math.pow(math.max(1, scale), 0.8);

  Widget _huge(String line, Color ink, double size) => Text(
    line,
    maxLines: 1,
    softWrap: false,
    textScaler: TextScaler.noScaling,
    style: KadenzBrand.display(size, color: ink, height: 1.13),
  );

  /// Always one line, so that it takes little from the answer below it.
  Widget _againLine(
    AppLocalizations l,
    Color ink,
    double width,
    TextScaler scaler,
  ) {
    final line = l.resultSameAgain;
    final style = KadenzBrand.text(17, weight: FontWeight.w600, color: ink);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        line,
        maxLines: 1,
        softWrap: false,
        textScaler: TextScaler.noScaling,
        style: style.copyWith(
          fontSize: fitSize(line, style, width, scaler.scale(17)),
        ),
      ),
    );
  }

  List<Widget> _yesTop(
    AppLocalizations l,
    Color ink,
    double width,
    double height,
    double scale,
  ) {
    final short = height < ResultView.shortPanel;
    final compact = short || scale > 1.15;
    final check = short
        ? 56.0
        : compact
        ? 72.0
        : 112.0;
    final word = l.verdictYes;
    final style = KadenzBrand.display(100, height: 1.16);
    final size = fitSize(
      word,
      style,
      width - check - 8,
      math.min(_wordSize(256, scale), height * (short ? 0.36 : 0.45)),
    );
    final name = outcome.holderName;
    return [
      SizedBox(height: compact ? 0 : 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            word,
            textScaler: TextScaler.noScaling,
            style: KadenzBrand.display(size, color: ink, height: 1.16),
          ),
          SymbolIcon(Symbol.check, size: check, color: ink),
        ],
      ),
      SizedBox(height: short ? 2 : 14),
      Headline(name ?? l.resultOnePerson, size: short ? 32 : 50, color: ink),
      if (outcome.reason == Reason.back)
        Text(
          l.resultBack,
          style: KadenzBrand.text(21, weight: FontWeight.w600, color: ink),
        ),
      if (outcome.guestOf case final host?)
        Text(
          l.resultGuestOf(host),
          style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
        ),
    ];
  }

  List<Widget> _passTop(
    AppLocalizations l,
    PassInfo pass,
    Color ink,
    double width,
    double height,
    double scale,
  ) {
    final short = height < ResultView.shortPanel;
    // The same yes, then what the pass is: word for word the largest first.
    final word = outcome.verdict.label(l);
    final style = KadenzBrand.display(100);
    final check = short ? 48.0 : 72.0;
    final size = fitSize(
      word,
      style,
      width - check - 8,
      math.min(_wordSize(180, scale), height * (short ? 0.3 : 0.28)),
    );
    final kind = pass.kindWord(l);
    final name = pass.nameLine(l);
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            word,
            textScaler: TextScaler.noScaling,
            style: KadenzBrand.display(size, color: ink, height: 1.16),
          ),
          SymbolIcon(Symbol.check, size: check, color: ink),
        ],
      ),
      Headline(kind, size: short ? 30 : 50, color: ink),
      if (name != null) Headline(name, size: short ? 24 : 34, color: ink),
      if (pass.from case final from?)
        Text(
          from,
          style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
        ),
    ];
  }

  /// All three places, always in the same order; where the pass is no good the
  /// field is dashed and its icon crossed out.
  Widget _passBottom(
    AppLocalizations l,
    PassInfo pass,
    double width,
    double scale,
    OutcomeText text,
  ) {
    final ink = outcome.verdict.ink;
    // Side by side only while the longest word still fits its field.
    final rows = scale > 1.3 || width < 260;
    final fields = [
      for (final place in Place.values)
        _PlaceField(
          place: place,
          good: pass.goodFor(place),
          ink: ink,
          ground: outcome.verdict.ground,
          wide: rows,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        _rule(ink),
        if (rows)
          for (final field in fields)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: field)
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, field) in fields.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(child: field),
                ],
              ],
            ),
          ),
        if (text.note case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              note,
              style: KadenzBrand.text(16, weight: FontWeight.w600, color: ink),
            ),
          ),
      ],
    );
  }

  Widget _rule(Color ink) => Container(
    height: 3,
    margin: const EdgeInsets.only(bottom: 12),
    color: ink,
  );

  Widget _yesBottom(AppLocalizations l, Color ink, OutcomeText text) {
    final style = KadenzBrand.display(34, color: ink, height: 1.3);
    final number = outcome.number;
    final right = number != null
        ? l.resultTicketNumber(number)
        : outcome.ticketType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _rule(ink),
        if (text.note case final note?)
          Text(
            note,
            style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
          )
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            children: [
              // Without a name the line above already says it.
              if (outcome.holderName != null)
                Text(l.resultOnePerson, style: style),
              if (right != null) Text(right, style: style),
            ],
          ),
      ],
    );
  }

  List<Widget> _otherTop(
    AppLocalizations l,
    Color ink,
    double width,
    double height,
    TextScaler scaler,
    String? since,
    OutcomeText text,
  ) {
    final scale = scaler.scale(16) / 16;
    final short = height < ResultView.shortPanel;
    final compact = scale > 1.15;
    final symbol = short
        ? 48.0
        : compact
        ? 60.0
        : 84.0;
    final style = KadenzBrand.display(100);
    final max = math.min(_wordSize(142, scale), height * (short ? 0.36 : 0.24));
    final detail = [
      if (text.name case final name?)
        Padding(
          padding: EdgeInsets.only(top: short ? 2 : 8),
          child: Headline(name, size: short ? 24 : 34, color: ink),
        ),
      if (text.detail case final detail?)
        Padding(
          padding: EdgeInsets.only(top: short ? 2 : 8),
          child: Text(
            detail,
            style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
          ),
        ),
    ];
    // Sideways: symbol and word on one line.
    if (short) {
      final word = outcome.verdict.label(l);
      return [
        Row(
          children: [
            SymbolIcon(outcome.verdict.symbol, size: symbol, color: ink),
            const SizedBox(width: 16),
            _huge(word, ink, fitSize(word, style, width - symbol - 16, max)),
          ],
        ),
        ...detail,
        if (since != null)
          Text(
            since,
            style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
          ),
      ];
    }
    return [
      Row(
        children: [
          SymbolIcon(outcome.verdict.symbol, size: symbol, color: ink),
          if (since != null) ...[
            const SizedBox(width: 16),
            // One line: a time that wraps is slower to read.
            Text(
              since,
              textScaler: TextScaler.noScaling,
              style: KadenzBrand.display(
                fitSize(
                  since,
                  KadenzBrand.display(36),
                  width - symbol - 16,
                  scaler.scale(36),
                ),
                color: ink,
              ),
            ),
          ],
        ],
      ),
      SizedBox(height: compact ? 4 : 12),
      for (final line in outcome.verdict.words(l).split('\n'))
        _huge(line, ink, fitSize(line, style, width, max)),
      ...detail,
    ];
  }

  Widget _say(Color ink, OutcomeText text) {
    final say = text.say;
    final note = text.note;
    if (say == null && note == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _rule(ink),
        if (say != null)
          Text(
            say,
            style: KadenzBrand.text(
              21,
              weight: FontWeight.w600,
              color: ink,
              height: 1.32,
            ),
          ),
        if (note != null)
          Padding(
            padding: EdgeInsets.only(top: say == null ? 0 : 6),
            child: Text(note, style: KadenzBrand.text(16, color: ink)),
          ),
      ],
    );
  }
}

/// One of the three places of a pass.
class _PlaceField extends StatelessWidget {
  const _PlaceField({
    required this.place,
    required this.good,
    required this.ink,
    required this.ground,
    required this.wide,
  });

  final Place place;
  final bool good;
  final Color ink;
  final Color ground;

  /// Icon beside the word instead of above it.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final color = good ? ground : ink;
    final label = place.label(l);
    const size = 30.0;
    final icon = SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          SymbolIcon(place.symbol, size: size, color: color),
          if (!good)
            CustomPaint(size: const Size.square(size), painter: _Strike(color)),
        ],
      ),
    );
    final word = LayoutBuilder(
      builder: (context, box) {
        final style = KadenzBrand.text(
          15,
          weight: FontWeight.w600,
          color: color,
        );
        final wanted = MediaQuery.textScalerOf(context).scale(15);
        return Text(
          label,
          textAlign: wide ? TextAlign.start : TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: style.copyWith(
            fontSize: fitSize(label, style, box.maxWidth, wanted),
          ),
        );
      },
    );
    final content = wide
        ? Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(child: word),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              _Sized(child: word),
            ],
          );
    return CustomPaint(
      painter: good ? null : _DashedBox(ink),
      child: Container(
        key: ValueKey('place_${place.name}_${good ? 'good' : 'not'}'),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: good
            ? BoxDecoration(color: ink, borderRadius: BorderRadius.circular(10))
            : null,
        child: content,
      ),
    );
  }
}

/// Full width for a child that measures itself, inside [IntrinsicHeight].
class _Sized extends StatelessWidget {
  const _Sized({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: MediaQuery.textScalerOf(context).scale(15) * 1.4,
    child: Center(child: child),
  );
}

class _Strike extends CustomPainter {
  const _Strike(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
    Offset(2, size.height - 2),
    Offset(size.width - 2, 2),
    Paint()
      ..strokeWidth = 3
      ..color = color,
  );

  @override
  bool shouldRepaint(_Strike old) => old.color != color;
}

class _DashedBox extends CustomPainter {
  const _DashedBox(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(10),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 10) {
        canvas.drawPath(metric.extractPath(at, at + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}

/// The one button an answer can have, in the colours of the answer.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.ground,
    required this.ink,
    required this.onPressed,
    this.quiet = false,
  });

  final String label;
  final Color ground;
  final Color ink;
  final VoidCallback? onPressed;

  /// An outline only: most guests do without it.
  final bool quiet;

  @override
  Widget build(BuildContext context) => FocusRing(
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: quiet ? ground : ink,
        foregroundColor: quiet ? ink : ground,
        side: quiet ? BorderSide(color: ink, width: 2) : null,
        minimumSize: Size(64, quiet ? 52 : 60),
        padding: EdgeInsets.symmetric(
          horizontal: quiet ? 12 : 20,
          vertical: 10,
        ),
        textStyle: KadenzBrand.text(quiet ? 17 : 18, weight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      // It stays on screen under the answer, so it grows only so far.
      child: Text(
        label,
        textAlign: TextAlign.center,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
      ),
    ),
  );
}
