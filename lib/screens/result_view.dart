import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../scanning/verdict.dart';
import '../theme/brand.dart';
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
    this.serial = 0,
    this.onTap,
  });

  final Outcome outcome;
  final String eventTitle;
  final DateTime now;
  final bool retrying;

  /// A new number is a new announcement, also for the same words again.
  final int serial;

  /// Holds or closes the answer.
  final VoidCallback? onTap;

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
    final announcement = [
      verdict.label(l),
      ?since,
      if (verdict == Verdict.yes) ?outcome.holderName,
      if (verdict == Verdict.yes && outcome.number != null)
        l.resultTicketNumber(outcome.number!),
      if (verdict == Verdict.yes) ?outcome.ticketType,
      if (outcome.guestOf case final host?) l.resultGuestOf(host),
      ?text.detail,
      ?text.say,
      ?text.note,
    ].join('. ').replaceAll('..', '.');

    return AnnotatedRegion<SystemUiOverlayStyle>(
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
                                children: verdict == Verdict.yes
                                    ? _yesTop(l, ink, width, height, scale)
                                    : _otherTop(
                                        l,
                                        ink,
                                        width,
                                        height,
                                        scaler,
                                        since,
                                        text,
                                      ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: verdict == Verdict.yes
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
      if (outcome.guestOf case final host?)
        Text(
          l.resultGuestOf(host),
          style: KadenzBrand.text(18, weight: FontWeight.w600, color: ink),
        ),
    ];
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
