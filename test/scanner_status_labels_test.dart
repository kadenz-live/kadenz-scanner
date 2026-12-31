import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/l10n/app_localizations.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/scanner_status_labels.dart';
import 'package:kadenz_scanner/theme/brand.dart';

void main() {
  Future<AppLocalizations> strings(String language) =>
      AppLocalizations.delegate.load(Locale(language));

  test('the words of every answer, German and English', () async {
    final de = await strings('de');
    final en = await strings('en');
    expect(
      [for (final v in Verdict.values) v.label(de)],
      [
        'JA',
        'RAUS',
        'SCHON DRIN',
        'GERADE ERST RAUS',
        'SCHON DRAUSSEN',
        'WAR NOCH NICHT DRIN',
        'NICHT WIEDER REIN',
        'KEIN RAUS-SCAN',
        'NUR VORN',
        'NOCH NICHT',
        'VORBEI',
        'NUR MIT PASS',
        'FALSCHES EVENT',
        'FALSCHER TAG',
        'UNGÜLTIG',
        'KEIN TICKET',
        'NICHT GEPRÜFT',
        'NICHT GEFUNDEN',
      ],
    );
    expect(
      [for (final v in Verdict.values) v.label(en)],
      [
        'YES',
        'OUT',
        'ALREADY IN',
        'ONLY JUST OUT',
        'ALREADY OUT',
        'NOT IN YET',
        'NO WAY BACK IN',
        'NO SCAN OUT',
        'FRONT ONLY',
        'NOT YET',
        'EXPIRED',
        'PASSES ONLY',
        'WRONG EVENT',
        'WRONG DAY',
        'NOT VALID',
        'NO TICKET',
        'NOT CHECKED',
        'NOT FOUND',
      ],
    );
  });

  test('only what went through is green, and no answer without a verdict is '
      'red', () {
    for (final verdict in Verdict.values) {
      expect(
        verdict.ground == KadenzBrand.yesGround,
        verdict == Verdict.yes || verdict == Verdict.wentOut,
      );
    }
    // Out must not pass for in: its symbol is another one.
    expect(Verdict.wentOut.symbol, isNot(Verdict.yes.symbol));
    expect(Verdict.notChecked.ground, KadenzBrand.paper);
    expect(Verdict.notInList.ground, KadenzBrand.paper);
  });

  test('German speaks of "Du" and "Account", without a gender colon', () async {
    final source = await strings('de');
    for (final text in [
      source.loginLead,
      source.passkeyBody,
      source.sessionBody('21:10'),
      source.doublesBody,
    ]) {
      expect(text, isNot(contains('Konto')));
      expect(text, isNot(matches(RegExp(r'\bSie\b.*\bIhr(e|en)\b'))));
      expect(text, isNot(matches(RegExp(r'\w:in(nen)?\b'))));
    }
  });
}
