import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_services.dart';
import '../camera/scan_camera.dart';
import '../l10n/app_localizations.dart';
import '../models/scanner_event.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../services/offline_controller.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import 'conflict_list_screen.dart';
import 'login_screen.dart';
import 'name_or_code_screen.dart';
import 'result_view.dart';
import 'settings_screen.dart';

/// Why the scanner was left, other than "back".
enum ScannerExit {
  otherEvent,
  signOut,

  /// The account may not work this door any more.
  noAccess,
}

/// The door of one event. It draws what [DoorMachine] says and owns the camera.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.services, required this.event});

  final AppServices services;
  final ScannerEvent event;

  /// Height of the camera strip under an answer, as in the design. It includes
  /// the home indicator, and grows a little with large text.
  static double stripHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Sideways the answer needs the height more than the strip does.
    if (MediaQuery.sizeOf(context).height < 500) return 120 + bottom;
    final content = 162 + 64 * (scale - 1).clamp(0.0, 1.0);
    return math.max(196, content + bottom);
  }

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  late final ScanCamera _camera;
  final List<StreamSubscription<String>> _sources = [];
  DoorMachine? _machine;
  int _spoken = 0;

  bool _screenReader = false;

  /// The state of the network the banner shows, and the one already heard.
  _Network? _shownNetwork;
  _Network? _heardNetwork;

  /// Another screen lies over the scanner.
  bool _covered = false;

  bool _leaving = false;

  AppServices get _services => widget.services;

  @override
  void initState() {
    super.initState();
    _camera = _services.cameraFactory();
    for (final source in [_camera, ..._services.extraSources]) {
      _sources.add(source.payloads.listen((code) => _machine?.see(code)));
    }
    WidgetsBinding.instance.addObserver(this);
    // The camera may only be started once its preview is mounted — starting
    // from initState would race the first frame and the plugin would report
    // `controllerNotAttached`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_camera.start());
    });
    unawaited(_open());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _screenReader = MediaQuery.accessibleNavigationOf(context);
    _machine?.screenReader = _screenReader;
  }

  Future<void> _open() async {
    final deviceId = await _services.auth.deviceId();
    if (!mounted) return;
    final machine = DoorMachine(
      api: _services.api,
      list: OfflineController(
        api: _services.api,
        eventId: widget.event.id,
        deviceId: deviceId,
        store: _services.store,
        clock: _services.clock,
      ),
      event: widget.event,
      clock: _services.clock,
    )..addListener(_onDoor);
    machine.screenReader = _screenReader;
    setState(() => _machine = machine);
    await machine.open();
  }

  void _onDoor() {
    if (!mounted || _leaving) return;
    final machine = _machine!;
    if (machine.accessLost) {
      _leaveDoor();
      return;
    }
    final state = machine.state;
    if (state is Answered && state.serial != _spoken) {
      _spoken = state.serial;
      unawaited(_services.feedback.play(state.outcome.verdict.tone));
    }
    final network = _Network.of(machine);
    if (network == null) {
      _shownNetwork = _heardNetwork = null;
    } else if (state is Answered) {
      // The banner is hidden now; what it showed is not said again.
      _heardNetwork = _shownNetwork;
    } else if (state is! Checking) {
      // While a ticket is checked the answer is about to cover the banner.
      _shownNetwork = network;
    }
    setState(() {});
    if (_covered) return;
    if (machine.sessionEnded) {
      unawaited(_signInAgain());
    } else if (machine.doubles != null && state is Watching) {
      unawaited(_showDoubles());
    }
  }

  /// Back to the choice of events, from under whatever lies on the scanner.
  void _leaveDoor() {
    _leaving = true;
    final own = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((route) => route == own)
      ..pop(ScannerExit.noAccess);
  }

  /// Mirror of the plugin's own lifecycle policy for an app-owned controller:
  /// release the camera when the app goes inactive (a call, control centre,
  /// the app switcher) and take it back on resume. Without this the preview
  /// comes back frozen after a phone call — the door then stares at a still
  /// image that never scans.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_camera.status.value.fault == ScanCameraFault.permissionDenied) return;
    switch (state) {
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        return;
      case AppLifecycleState.resumed:
        if (!_covered) unawaited(_camera.start());
      case AppLifecycleState.inactive:
        unawaited(_camera.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final source in _sources) {
      unawaited(source.cancel());
    }
    unawaited(_camera.dispose());
    final machine = _machine;
    if (machine != null) {
      machine
        ..removeListener(_onDoor)
        ..dispose();
      machine.list.dispose();
    }
    super.dispose();
  }

  /// Opens [screen] over the scanner. Nothing is scanned while it is there.
  Future<T?> _cover<T>(Widget screen) async {
    _covered = true;
    _machine?.pause();
    await _camera.stop();
    if (!mounted) return null;
    final result = await Navigator.of(
      context,
    ).push<T>(MaterialPageRoute<T>(builder: (_) => screen));
    if (!mounted || _leaving) return null;
    _covered = false;
    _machine?.resume();
    await _camera.start();
    return result;
  }

  Future<void> _signInAgain() async {
    final machine = _machine!;
    await _cover<void>(
      LoginScreen(
        services: _services,
        relogin: true,
        waiting: machine.waiting,
        onSignedIn: (context) => Navigator.pop(context),
      ),
    );
    if (mounted) await machine.resumeSession();
  }

  Future<void> _showDoubles() async {
    final machine = _machine!;
    final doubles = machine.doubles!;
    machine.dismissDoubles();
    await _cover<void>(ConflictListScreen(result: doubles));
  }

  Future<void> _search() async {
    final machine = _machine!;
    machine.dismiss();
    final code = await _cover<String>(
      NameOrCodeScreen(machine: machine, feedback: _services.feedback),
    );
    if (!mounted || _leaving) return;
    if (code != null) {
      await machine.typed(code);
    } else {
      _onDoor();
    }
  }

  Future<void> _more() async {
    final machine = _machine!;
    final exit = await _cover<ScannerExit>(
      SettingsScreen(machine: machine, camera: _camera, services: _services),
    );
    if (!mounted || _leaving) return;
    if (exit != null) {
      Navigator.of(context).pop(exit);
    } else {
      _onDoor();
    }
  }

  @override
  Widget build(BuildContext context) {
    final machine = _machine;
    final state = machine?.state ?? const Watching();
    final answered = state is Answered ? state : null;
    final strip = ScannerScreen.stripHeight(context);

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              // One preview for both views: under an answer it moves into the
              // strip, without being rebuilt.
              Positioned(
                key: const ValueKey('camera'),
                left: 0,
                right: 0,
                bottom: 0,
                top: answered == null ? 0 : box.maxHeight - strip,
                child: ValueListenableBuilder<ScanCameraStatus>(
                  valueListenable: _camera.status,
                  builder: (context, status, _) => status.fault == null
                      ? _camera.buildPreview(context)
                      : const ColoredBox(color: KadenzBrand.ink),
                ),
              ),
              if (machine != null && answered != null) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: strip,
                  child: ResultView(
                    outcome: answered.outcome,
                    eventTitle: widget.event.title,
                    now: _services.clock(),
                    retrying: answered.retrying,
                    serial: answered.serial,
                    onTap: machine.tapAnswer,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: strip,
                  child: _Strip(
                    machine: machine,
                    state: answered,
                    onSearch: () => unawaited(_search()),
                  ),
                ),
              ] else
                _Viewfinder(
                  announceNetwork:
                      machine != null && _Network.of(machine) != _heardNetwork,
                  event: widget.event,
                  machine: machine,
                  camera: _camera,
                  onSearch: () => unawaited(_search()),
                  onMore: () => unawaited(_more()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The camera with what lies on it while nothing is being answered.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.announceNetwork,
    required this.event,
    required this.machine,
    required this.camera,
    required this.onSearch,
    required this.onMore,
  });

  final bool announceNetwork;
  final ScannerEvent event;
  final DoorMachine? machine;
  final ScanCamera camera;
  final VoidCallback onSearch;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final machine = this.machine;
    final checking = machine?.state is Checking;
    final inside = machine?.inside ?? event.ticketsUsed;
    final total = machine?.total ?? event.ticketsTotal;

    final header = ColoredBox(
      color: KadenzBrand.cameraScrim,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                event.title,
                style: KadenzBrand.text(18, weight: FontWeight.w600),
              ),
              Semantics(
                label: l.scannerCountLabel(inside, total),
                excludeSemantics: true,
                child: Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Text(
                        '$inside',
                        style: KadenzBrand.display(
                          64,
                          color: KadenzBrand.paper,
                          height: 1.15,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        l.scannerOfTotal(total),
                        style: KadenzBrand.text(18, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ValueListenableBuilder<ScanCameraStatus>(
      valueListenable: camera.status,
      builder: (context, status, _) => LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // With large text or little height these scroll, and the buttons
            // below stay in reach.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    if (machine != null)
                      _Banner(machine, announce: announceNetwork),
                  ],
                ),
              ),
            ),
            Expanded(
              child: status.fault != null
                  ? _CameraFault(
                      status.fault!,
                      onRetry: () => unawaited(camera.start()),
                    )
                  : _Aim(checking: checking),
            ),
            _BottomBar(
              torch: status.torch,
              online: machine != null && !machine.offline,
              onTorch: () => unawaited(camera.toggleTorch()),
              onSearch: onSearch,
              onMore: machine == null ? null : onMore,
            ),
          ],
        ),
      ),
    );
  }
}

class _Aim extends StatelessWidget {
  const _Aim({required this.checking});

  final bool checking;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  container: true,
                  label: l.scannerHint,
                  child: const CustomPaint(painter: CornersPainter()),
                ),
                if (checking)
                  Center(
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: const ShapeDecoration(
                          color: KadenzBrand.paper,
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          l.scannerChecking,
                          textAlign: TextAlign.center,
                          style: KadenzBrand.text(
                            17,
                            weight: FontWeight.w600,
                            color: KadenzBrand.onPaper,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the banner is about.
enum _Network {
  back,
  offline,
  offlineWithoutList;

  static _Network? of(DoorMachine machine) {
    if (machine.sending != null) return back;
    if (!machine.offline) return null;
    return machine.list.isReady ? offline : offlineWithoutList;
  }
}

/// Says that the network is gone, or back. Nothing to tap: the app sorts it
/// out by itself.
class _Banner extends StatelessWidget {
  const _Banner(this.machine, {required this.announce});

  final DoorMachine machine;

  /// Only a state that has not been heard yet is announced.
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final sending = machine.sending;
    if (sending == null && !machine.offline) return const SizedBox.shrink();
    final (symbol, title, body) = sending != null
        ? (Symbol.smallCheck, l.backTitle, l.backSending(sending))
        : (
            Symbol.wifiOff,
            machine.list.isReady ? l.offlineTitle : l.offlineNoList,
            machine.list.isReady || machine.waiting > 0
                ? l.offlineWaiting(machine.waiting)
                : null,
          );
    // With large text the title alone, or the banner would fill the screen.
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
    return ColoredBox(
      color: KadenzBrand.paper,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          children: [
            SymbolIcon(symbol, size: 30, color: KadenzBrand.onPaper),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Alone in the live region: a count that changes is not
                  // announced.
                  Semantics(
                    container: true,
                    liveRegion: announce,
                    child: Text(
                      title,
                      style: KadenzBrand.text(
                        17,
                        weight: FontWeight.w600,
                        color: KadenzBrand.onPaper,
                      ),
                    ),
                  ),
                  if (body != null && !large)
                    Semantics(
                      container: true,
                      child: Text(
                        body,
                        style: KadenzBrand.text(15, color: KadenzBrand.onPaper),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraFault extends StatelessWidget {
  const _CameraFault(this.fault, {required this.onRetry});

  final ScanCameraFault fault;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final (title, hint) = switch (fault) {
      ScanCameraFault.permissionDenied => (l.cameraDenied, l.cameraDeniedHint),
      ScanCameraFault.unsupported => (l.cameraUnsupported, l.cameraFaultHint),
      ScanCameraFault.unknown => (l.cameraError, l.cameraFaultHint),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: KadenzBrand.text(20, weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: KadenzBrand.text(17, color: KadenzBrand.soft),
            ),
            if (fault != ScanCameraFault.unsupported) ...[
              const SizedBox(height: 16),
              PrimaryButton(l.cameraRetry, onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.torch,
    required this.online,
    required this.onTorch,
    required this.onSearch,
    required this.onMore,
  });

  final ScanTorch torch;
  final bool online;
  final VoidCallback onTorch;
  final VoidCallback onSearch;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final light = _RoundButton(
      symbol: Symbol.torch,
      label: l.scannerTorch,
      on: torch == ScanTorch.on,
      toggle: true,
      onPressed: torch == ScanTorch.unavailable ? null : onTorch,
    );
    final search = SearchPill(online: online, onPressed: onSearch);
    final more = _RoundButton(
      symbol: Symbol.menu,
      label: l.scannerMore,
      onPressed: onMore,
    );
    // With large text the pill gets its own line.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;

    return ColoredBox(
      color: KadenzBrand.cameraBar,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    search,
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [light, more],
                    ),
                  ],
                )
              : Row(
                  children: [
                    light,
                    const SizedBox(width: 14),
                    Expanded(child: search),
                    const SizedBox(width: 14),
                    more,
                  ],
                ),
        ),
      ),
    );
  }
}

/// The way to a guest without a code. Without a network it says so instead.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.online, required this.onPressed});

  final bool online;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (!online) {
      return Semantics(
        button: true,
        enabled: false,
        child: CustomPaint(
          painter: const _DashedStadium(KadenzBrand.muted),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              l.scannerNameNeedsNetwork,
              textAlign: TextAlign.center,
              style: KadenzBrand.text(
                15,
                weight: FontWeight.w600,
                color: KadenzBrand.paper,
              ),
            ),
          ),
        ),
      );
    }
    final pill = FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: KadenzBrand.paper,
        foregroundColor: KadenzBrand.onPaper,
        minimumSize: const Size(64, 64),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        textStyle: KadenzBrand.text(17, weight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SymbolIcon(Symbol.search, size: 22, color: KadenzBrand.onPaper),
          const SizedBox(width: 8),
          Flexible(
            child: Text(l.scannerNameOrCode, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    return FocusRing(child: pill);
  }
}

class _DashedStadium extends CustomPainter {
  const _DashedStadium(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          Radius.circular(size.height / 2),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 9) {
        canvas.drawPath(metric.extractPath(at, at + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadium old) => old.color != color;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.symbol,
    required this.label,
    required this.onPressed,
    this.on = false,
    this.toggle = false,
  });

  final Symbol symbol;
  final String label;
  final VoidCallback? onPressed;
  final bool on;
  final bool toggle;

  @override
  Widget build(BuildContext context) {
    final color = on
        ? KadenzBrand.onPaper
        : onPressed == null
        ? KadenzBrand.cardBorder
        : KadenzBrand.paper;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      toggled: toggle ? on : null,
      label: label,
      child: FocusRing(
        child: Material(
          color: on ? KadenzBrand.bronze : Colors.transparent,
          shape: StadiumBorder(
            side: BorderSide(
              color: on ? KadenzBrand.bronze : KadenzBrand.muted,
              width: 1.5,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SymbolIcon(symbol, color: color),
                      Text(
                        label,
                        style: KadenzBrand.text(
                          12,
                          weight: FontWeight.w600,
                          color: color,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The camera strip under an answer: where the next code goes.
class _Strip extends StatelessWidget {
  const _Strip({
    required this.machine,
    required this.state,
    required this.onSearch,
  });

  final DoorMachine machine;
  final Answered state;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final verdict = state.outcome.verdict;
    // After a no, the next step is often the name.
    final offerSearch = verdict.tone == Tone.no || verdict.tone == Tone.already;

    return ColoredBox(
      // Dense enough for the caption over a bright camera image.
      color: KadenzBrand.cameraScrimLight,
      child: SafeArea(
        top: false,
        child: CustomPaint(
          painter: const _StripCorners(),
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    state.held
                        ? l.stripHeld
                        : state.retrying
                        ? l.stripKeep
                        : l.stripNext,
                    textAlign: TextAlign.center,
                    style: KadenzBrand.text(
                      16,
                      weight: FontWeight.w600,
                      color: KadenzBrand.paper,
                    ),
                  ),
                  SizedBox(height: offerSearch ? 20 : 8),
                  if (offerSearch)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 220),
                        child: SearchPill(
                          online: !machine.offline,
                          onPressed: onSearch,
                        ),
                      ),
                    )
                  else
                    Semantics(
                      label: l.countInside(machine.inside),
                      excludeSemantics: true,
                      child: Text.rich(
                        // Already large; the caption above scales in full.
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${machine.inside}',
                              style: KadenzBrand.display(
                                48,
                                color: KadenzBrand.paper,
                              ),
                            ),
                            TextSpan(
                              text: l
                                  .countInside(machine.inside)
                                  .replaceFirst('${machine.inside}', ''),
                            ),
                          ],
                          style: KadenzBrand.text(
                            18,
                            weight: FontWeight.w600,
                            color: KadenzBrand.paper,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StripCorners extends CustomPainter {
  const _StripCorners();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(16, 10);
    const CornersPainter(
      arm: 28,
      width: 3,
    ).paint(canvas, Size(size.width - 32, size.height - 36));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripCorners old) => false;
}
