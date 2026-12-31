import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/brand.dart';
import 'type.dart';
import 'focus_ring.dart';
import 'symbols.dart';

/// The text size of the phone, as far as the longest word of [label] still
/// fits a button that is [inset] narrower than the screen: no word is broken.
TextScaler _wholeWords(
  BuildContext context,
  String label,
  TextStyle style, {
  required double inset,
}) {
  final size = style.fontSize!;
  final longest = label
      .split(' ')
      .reduce((a, b) => a.length >= b.length ? a : b);
  final fitted = fitSize(
    longest,
    style,
    MediaQuery.sizeOf(context).width - inset,
    MediaQuery.textScalerOf(context).scale(size),
  );
  return TextScaler.linear(fitted / size);
}

/// The paper pill: the one thing to do on a screen.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => FocusRing(
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: KadenzBrand.paper,
        foregroundColor: KadenzBrand.onPaper,
        disabledBackgroundColor: KadenzBrand.muted,
        disabledForegroundColor: KadenzBrand.onPaper,
        minimumSize: const Size(64, 60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        textStyle: KadenzBrand.text(18, weight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      child: busy
          ? SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: KadenzBrand.onPaper,
                semanticsLabel:
                    '$label. ${AppLocalizations.of(context)!.loading}',
              ),
            )
          : Text(
              label,
              textAlign: TextAlign.center,
              textScaler: _wholeWords(
                context,
                label,
                KadenzBrand.text(18, weight: FontWeight.w600),
                inset: 96,
              ),
            ),
    ),
  );
}

/// A quiet bronze link.
class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = KadenzBrand.text(16, weight: FontWeight.w600);
    final scaler = _wholeWords(context, label, style, inset: 64);
    return FocusRing(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: KadenzBrand.bronze,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          textStyle: style,
        ),
        child: Text(label, textAlign: TextAlign.center, textScaler: scaler),
      ),
    );
  }
}

/// "Back" at the top left.
class BackLink extends StatelessWidget {
  const BackLink(this.label, {super.key, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FocusRing(
      child: TextButton(
        onPressed: onPressed ?? () => Navigator.maybePop(context),
        style: TextButton.styleFrom(
          foregroundColor: KadenzBrand.bronze,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.only(right: 8),
          textStyle: KadenzBrand.text(16, weight: FontWeight.w600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SymbolIcon(Symbol.back, size: 22, color: KadenzBrand.bronze),
            const SizedBox(width: 6),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    ),
  );
}

/// Pill-shaped text field with its label above.
class PillField extends StatelessWidget {
  const PillField({
    super.key,
    required this.label,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.suffix,
    this.prefix,
    this.accent = false,
    this.autofocus = false,
    this.showLabel = true,
    this.autofillHints,
    this.focusNode,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;
  final Widget? prefix;

  /// A bronze border: the field this screen is about.
  final bool accent;
  final bool autofocus;
  final bool showLabel;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;

  /// What is wrong with this field; shown under it and read with it.
  final String? error;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide(color: color, width: width),
    );
    final idle = accent
        ? border(KadenzBrand.bronze, 2.5)
        : border(KadenzBrand.muted, 1.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: KadenzBrand.text(15, weight: FontWeight.w600),
              ),
            ),
          ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            obscureText: obscure,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            onChanged: onChanged,
            autofocus: autofocus,
            autofillHints: autofillHints,
            autocorrect: false,
            enableSuggestions: false,
            style: KadenzBrand.text(17, color: KadenzBrand.paper),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 22,
                vertical: 16,
              ),
              prefixIcon: prefix,
              suffixIcon: suffix,
              enabledBorder: idle,
              focusedBorder: border(KadenzBrand.bronze, 2.5),
              errorText: error,
              errorMaxLines: 6,
              errorStyle: KadenzBrand.text(
                16,
                weight: FontWeight.w600,
                color: KadenzBrand.problem,
              ),
              errorBorder: border(KadenzBrand.problem, 2.5),
              focusedErrorBorder: border(KadenzBrand.problem, 2.5),
            ),
          ),
        ),
      ],
    );
  }
}
