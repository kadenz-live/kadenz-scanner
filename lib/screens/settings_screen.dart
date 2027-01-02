import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

import '../app_services.dart';
import '../camera/scan_camera.dart';
import '../l10n/app_localizations.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../services/manifest_verifier.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';
import 'scanner_screen.dart';
import 'scanner_status_labels.dart';

/// "More": one page with everything for the door. No address of a server, no
/// switches for developers.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.machine,
    required this.camera,
    required this.services,
  });

  final DoorMachine machine;
  final ScanCamera camera;
  final AppServices services;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _email = '';

  /// The camera row says its new value once it has been used.
  bool _switched = false;

  /// Whether this phone reads chips; null until it has said so.
  ChipRadio? _radio;

  /// What came of loading the list by hand.
  String? _loadResult;

  DoorMachine get _machine => widget.machine;

  @override
  void initState() {
    super.initState();
    _machine.addListener(_changed);
    unawaited(_loadUser());
    unawaited(_loadRadio());
  }

  Future<void> _loadRadio() async {
    final radio = await widget.services.chips.radio();
    if (mounted) setState(() => _radio = radio);
  }

  Future<void> _loadUser() async {
    final user = await widget.services.auth.currentUser();
    if (mounted && user != null) setState(() => _email = user.email);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _machine.removeListener(_changed);
    super.dispose();
  }

  Future<void> _reload(AppLocalizations l) async {
    // Gone first, so that the same result is announced again.
    setState(() => _loadResult = null);
    final loaded = await _machine.reloadList();
    if (!mounted) return;
    setState(() => _loadResult = loaded ? l.moreListLoaded : l.searchFailed);
  }

  Future<void> _signOut() async {
    if (_machine.waiting > 0) {
      final l = AppLocalizations.of(context)!;
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: KadenzBrand.card,
          scrollable: true,
          title: Text(
            l.signOut,
            style: KadenzBrand.display(30, color: KadenzBrand.paper),
          ),
          content: Text(l.signOutWaitingBody, style: KadenzBrand.text(17)),
          actions: [
            LinkButton(
              l.cancel,
              onPressed: () => Navigator.pop(context, false),
            ),
            LinkButton(
              l.signOut,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    if (mounted) Navigator.pop(context, ScannerExit.signOut);
  }

  String _rejection(AppLocalizations l, ManifestRejection r) => switch (r) {
    ManifestRejection.signatureInvalid => l.manifestRejectionSignatureInvalid,
    ManifestRejection.signatureMissing => l.manifestRejectionSignatureMissing,
    ManifestRejection.signatureUnknownKey =>
      l.manifestRejectionSignatureUnknownKey,
    ManifestRejection.malformed => l.manifestRejectionMalformed,
    ManifestRejection.wrongEvent => l.manifestRejectionWrongEvent,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final list = _machine.list;
    final rejection = list.lastRejection;
    final generated = list.manifestGeneratedAt;
    final ready = list.isReady && !list.isListStale && generated != null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                children: [
                  Headline(l.scannerMore, size: 38),
                  _Label(l.moreRecent),
                  if (_machine.history.isEmpty)
                    Text(
                      l.moreRecentEmpty,
                      style: KadenzBrand.text(16, color: KadenzBrand.soft),
                    ),
                  for (final entry in _machine.history.entries)
                    MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Text(
                              clockTime(entry.at, l.localeName),
                              style:
                                  KadenzBrand.text(
                                    16,
                                    color: KadenzBrand.soft,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            const SizedBox(width: 14),
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: entry.verdict.ground,
                                shape: BoxShape.circle,
                              ),
                              child: SymbolIcon(
                                entry.verdict.symbol,
                                size: 16,
                                color: entry.verdict.ink,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                entry.verdict.label(l),
                                style: KadenzBrand.text(
                                  16,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  _Label(l.moreSounds),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (label, tone) in [
                        (Verdict.yes.label(l), Tone.yes),
                        (Verdict.alreadyIn.label(l), Tone.already),
                        (l.moreSoundNo, Tone.no),
                        (Verdict.notChecked.label(l), Tone.open),
                      ])
                        FocusRing(
                          child: OutlinedButton(
                            onPressed: () =>
                                unawaited(widget.services.feedback.play(tone)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: KadenzBrand.paper,
                              side: const BorderSide(
                                color: KadenzBrand.muted,
                                width: 1.5,
                              ),
                              shape: const StadiumBorder(),
                              minimumSize: const Size(120, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              textStyle: KadenzBrand.text(
                                14,
                                weight: FontWeight.w600,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SymbolIcon(
                                  Symbol.speaker,
                                  size: 20,
                                  color: KadenzBrand.paper,
                                ),
                                const SizedBox(width: 8),
                                Flexible(child: Text(label)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  _Label(l.moreDoor),
                  _Row(
                    title: l.moreOtherEvent,
                    detail: l.moreNow(_machine.event.title),
                    onTap: () => Navigator.pop(context, ScannerExit.otherEvent),
                  ),
                  ValueListenableBuilder<ScanCameraStatus>(
                    valueListenable: widget.camera.status,
                    builder: (context, status, _) => _Row(
                      title: l.moreOtherCamera,
                      detail: l.moreNow(
                        status.facing == ScanCameraFacing.back
                            ? l.moreCameraBack
                            : l.moreCameraFront,
                      ),
                      live: _switched,
                      onTap: () {
                        setState(() => _switched = true);
                        unawaited(widget.camera.switchCamera());
                      },
                    ),
                  ),
                  _Row(
                    title: ready ? l.moreReady : l.moreNotReady,
                    detail: [
                      if (ready) ...[
                        l.moreReadyDetail(
                          list.manifestTicketCount,
                          clockTime(generated, l.localeName),
                        ),
                        l.moreReloadHint,
                      ] else
                        l.moreNotReadyDetail,
                      if (ready && !list.isManifestVerified)
                        l.offlineManifestUnverified,
                      if (rejection != null)
                        l.moreListRejected(_rejection(l, rejection)),
                      if (_machine.waiting > 0) l.moreWaiting(_machine.waiting),
                    ].join('\n'),
                    onTap: () => unawaited(_reload(l)),
                  ),
                  if (_loadResult case final result?)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          result,
                          style: KadenzBrand.text(16, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                  _Row(
                    title: l.settingsLicenses,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: l.appTitle,
                    ),
                  ),
                  _Row(
                    title: l.signOut,
                    detail: _email,
                    onTap: () => unawaited(_signOut()),
                  ),
                  if (_radio case final radio?) ...[
                    _Label(l.moreChips),
                    Text(switch (radio) {
                      ChipRadio.ready => l.moreChipsReady,
                      ChipRadio.off => l.moreChipsOff,
                      ChipRadio.none => l.moreChipsNone,
                    }, style: KadenzBrand.text(16, color: KadenzBrand.soft)),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            // Always in reach, however long the page gets.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: PrimaryButton(
                l.keepScanning,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: KadenzBrand.text(
          14,
          weight: FontWeight.w600,
          color: KadenzBrand.muted,
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.onTap,
    this.detail,
    this.live = false,
  });

  final bool live;
  final String title;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      liveRegion: live,
      child: FocusRing(
        radius: 4,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: KadenzBrand.cardBorder)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: KadenzBrand.text(17, weight: FontWeight.w600),
                ),
                if (detail case final text? when text.isNotEmpty)
                  Text(
                    text,
                    style: KadenzBrand.text(15, color: KadenzBrand.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
