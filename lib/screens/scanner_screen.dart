import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

import '../app_services.dart';
import '../camera/scan_camera.dart';
import '../l10n/app_localizations.dart';
import '../models/door_way.dart';
import '../models/scanner_event.dart';
import '../scanning/door_machine.dart';
import '../scanning/verdict.dart';
import '../services/offline_controller.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import 'chip_sheet.dart';
import 'conflict_list_screen.dart';
import 'login_screen.dart';
import 'name_or_code_screen.dart';
import 'place_choice.dart';
import 'result_view.dart';
import 'scanner_status_labels.dart';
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
  late final StreamSubscription<ChipTap> _taps;
  bool _readsChips = false;
  DoorMachine? _machine;
  int _spoken = 0;

  bool _screenReader = false;

  /// The state of the network the banner shows, and the one already heard.
  _Network? _shownNetwork;
  _Network? _heardNetwork;

  /// Another screen lies over the scanner.
  bool _covered = false;

  bool _leaving = false;

  /// "Change" was tapped: the question for the place is open.
  bool _changingPlace = false;

  AppServices get _services => widget.services;

  @override
  void initState() {
    super.initState();
    _camera = _services.cameraFactory();
    for (final source in [_camera, ..._services.extraSources]) {
      _sources.add(source.payloads.listen((code) => _machine?.see(code)));
    }
    _taps = _services.chips.taps.listen((tap) {
      // What does not fit says nothing here: a wallet or a phone may come close
      // without anybody meaning it.
      if (tap is ChipRead) _machine?.seeChip(tap.uid);
    });
    unawaited(_openRadio());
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

  /// Reading stays on for as long as the door is open, also under another
  /// screen: otherwise Android would react to the chips itself. NFC can be
  /// switched on and off meanwhile, so this runs on every return to the app.
  Future<void> _openRadio() async {
    final chips = _services.chips;
    final ready = await chips.radio() == ChipRadio.ready;
    if (!mounted) return;
    _readsChips = ready;
    _machine?.readsChips = ready;
    if (ready) await chips.start();
  }

  Future<void> _open() async {
    final deviceId = await _services.auth.deviceId();
    if (!mounted) return;
    final machine =
        DoorMachine(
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
          )
          ..screenReader = _screenReader
          ..readsChips = _readsChips
          // Last: it expects the machine to be there.
          ..addListener(_onDoor);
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
      // A repeat shows the first answer again, without a second sound.
      if (!state.silent) {
        unawaited(_services.feedback.play(state.outcome.verdict.tone));
      }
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
    if (state == AppLifecycleState.resumed) unawaited(_openRadio());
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
    unawaited(_taps.cancel());
    unawaited(_services.chips.stop());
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
  Future<T?> _cover<T>(Widget screen) => _coverWith(
    () => Navigator.of(
      context,
    ).push<T>(MaterialPageRoute<T>(builder: (_) => screen)),
  );

  Future<T?> _coverWith<T>(Future<T?> Function() open) async {
    _covered = true;
    _machine?.pause();
    await _camera.stop();
    if (!mounted) return null;
    final result = await open();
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

  void _changePlace() {
    _machine!
      ..dismiss()
      ..pause();
    setState(() => _changingPlace = true);
  }

  void _closePlace([Place? chosen]) {
    final machine = _machine!;
    if (chosen != null) machine.setPlace(chosen);
    machine.resume();
    setState(() => _changingPlace = false);
  }

  /// Ties a chip to the ticket of the answer on screen.
  Future<void> _tieChip(Answered answer, String ticketId) async {
    final machine = _machine!;
    machine.dismiss();
    await _coverWith<void>(
      () => showChipSheet(
        context,
        machine: machine,
        reader: _services.chips,
        feedback: _services.feedback,
        ticketId: ticketId,
        shown: answer.asked,
        replaces: machine.replacesChip(answer),
      ),
    );
    if (mounted && !_leaving) _onDoor();
  }

  /// Ends the chip of the answer on screen.
  Future<void> _endChip(Answered answer, String chipId) async {
    final machine = _machine!;
    machine.dismiss();
    await _coverWith<void>(
      () => showEndChipSheet(
        context,
        machine: machine,
        chipId: chipId,
        name: answer.outcome.holderName,
      ),
    );
    if (mounted && !_leaving) _onDoor();
  }

  /// An iPhone reads a chip only when asked. Shown where chips are in use.
  VoidCallback? _chipButton(DoorMachine? machine) =>
      machine != null &&
          machine.readsChips &&
          _services.chips.byButton &&
          machine.hasChips &&
          machine.place == Place.door
      ? () => unawaited(
          askForChip(AppLocalizations.of(context)!, _services.chips),
        )
      : null;

  Future<void> _search() async {
    final machine = _machine!;
    machine.dismiss();
    final code = await _cover<String>(
      NameOrCodeScreen(
        machine: machine,
        feedback: _services.feedback,
        chips: _services.chips,
      ),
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
    final onChip = _chipButton(machine);
    final tiesTo = answered == null ? null : machine?.tiesFrom(answered);
    final choosing =
        machine != null &&
        answered == null &&
        (machine.askPlace || _changingPlace);

    final door = Scaffold(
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
                    again: answered.again,
                    serial: answered.serial,
                    onTap: machine.tapAnswer,
                    onAction: () => unawaited(machine.act(answered.serial)),
                    onTieChip: tiesTo == null
                        ? null
                        : () => unawaited(_tieChip(answered, tiesTo)),
                    onEndChip: switch (answered.chipId) {
                      null => null,
                      final id => () => unawaited(_endChip(answered, id)),
                    },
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
                    onChip: onChip,
                  ),
                ),
              ] else if (choosing)
                PlaceChoice(
                  current: machine.askPlace ? null : machine.place,
                  onBack: _changingPlace
                      ? _closePlace
                      : () => Navigator.maybePop(context),
                  onChosen: _closePlace,
                )
              else
                _Viewfinder(
                  announceNetwork:
                      machine != null && _Network.of(machine) != _heardNetwork,
                  event: widget.event,
                  machine: machine,
                  camera: _camera,
                  onSearch: () => unawaited(_search()),
                  onMore: () => unawaited(_more()),
                  onChangePlace: _changePlace,
                  onChip: onChip,
                ),
            ],
          ),
        ),
      ),
    );
    // "Back" closes the question before it leaves the door.
    return PopScope(
      canPop: !_changingPlace,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _changingPlace) _closePlace();
      },
      child: door,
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
    required this.onChangePlace,
    required this.onChip,
  });

  final bool announceNetwork;
  final ScannerEvent event;
  final DoorMachine? machine;
  final ScanCamera camera;
  final VoidCallback onSearch;
  final VoidCallback onMore;
  final VoidCallback onChangePlace;
  final VoidCallback? onChip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final machine = this.machine;
    final place = machine?.place ?? Place.door;
    final showWays = machine?.showWays ?? false;
    final insideNow = machine?.insideNow;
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
              if (machine != null && machine.hasPasses)
                _PlaceRow(place, onChange: onChangePlace),
              // Nobody is counted backstage or at the pit.
              if (place == Place.door) ...[
                Semantics(
                  label: insideNow == null
                      ? l.scannerCountLabel(inside, total)
                      : l.scannerCountLabelLetIn(inside, total),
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
                          insideNow == null
                              ? l.scannerOfTotal(total)
                              : l.scannerOfTotalLetIn(total),
                          style: KadenzBrand.text(18, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                if (insideNow != null)
                  Semantics(
                    container: true,
                    child: Text(
                      '${l.countInsideNow(insideNow)}. ${l.noteNotForFire}',
                      style: KadenzBrand.text(15, color: KadenzBrand.soft),
                    ),
                  ),
              ],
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
              constraints: BoxConstraints(
                maxHeight: box.maxHeight * (showWays ? 0.36 : 0.45),
              ),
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
                  : _Aim(
                      checking: checking,
                      place: place,
                      way: showWays ? machine!.way : null,
                    ),
            ),
            // By the thumb, above the other buttons.
            if (onChip case final onChip?)
              ColoredBox(
                color: KadenzBrand.cameraScrim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: _ChipButton(onPressed: onChip),
                ),
              ),
            if (showWays) _WaySwitch(machine!.way, onChanged: machine.setWay),
            _BottomBar(
              torch: status.torch,
              online: machine != null && !machine.offline,
              // A typed code is looked up in the list on the phone.
              typedCodes: machine?.list.typesCodes ?? false,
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
  const _Aim({required this.checking, required this.place, this.way});

  final bool checking;
  final Place place;

  /// Set only where there are two ways: then it stands large in the picture.
  final Direction? way;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final way = this.way;
      // With little height, as sideways, the word takes the whole picture:
      // inside the corners it would be too small to read.
      if (way != null && !checking && box.maxHeight < 200) {
        final l = AppLocalizations.of(context)!;
        return Semantics(
          container: true,
          label: place == Place.door ? l.scannerHint : l.scannerHintPass,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(child: _WayPlate(way)),
            ),
          ),
        );
      }
      return _square(context);
    },
  );

  Widget _square(BuildContext context) {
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
                  label: place == Place.door
                      ? l.scannerHint
                      : l.scannerHintPass,
                  child: const CustomPaint(painter: CornersPainter()),
                ),
                if (way case final way? when !checking)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: FractionallySizedBox(
                        widthFactor: 0.8,
                        heightFactor: 0.34,
                        child: FittedBox(
                          alignment: Alignment.bottomCenter,
                          child: _WayPlate(way),
                        ),
                      ),
                    ),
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

/// "In" or "out" as large as the camera picture allows: word, arrow and fill
/// differ. The switch below says the same to a screen reader.
class _WayPlate extends StatelessWidget {
  const _WayPlate(this.way);

  final Direction way;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final leaving = way == Direction.leave;
    final ink = leaving ? KadenzBrand.onPaper : KadenzBrand.paper;
    final word = leaving ? l.wayOut : l.wayIn;
    return ExcludeSemantics(
      child: Container(
        key: ValueKey('way_plate_${way.wire}'),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 2),
        decoration: BoxDecoration(
          color: leaving ? KadenzBrand.paper : KadenzBrand.cameraBar,
          border: Border.all(color: KadenzBrand.paper, width: 4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SymbolIcon(
              leaving ? Symbol.leave : Symbol.enter,
              size: 56,
              color: ink,
            ),
            const SizedBox(width: 14),
            Text(
              word.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: KadenzBrand.display(64, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two ways. The one that is on is filled and ticked.
class _WaySwitch extends StatelessWidget {
  const _WaySwitch(this.way, {required this.onChanged});

  final Direction way;
  final ValueChanged<Direction> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    Widget side(Direction value) {
      final on = value == way;
      final ink = on ? KadenzBrand.onPaper : KadenzBrand.paper;
      final word = value == Direction.leave ? l.wayOut : l.wayIn;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          inMutuallyExclusiveGroup: true,
          label: l.wayNow(word),
          child: FocusRing(
            child: Material(
              color: on ? KadenzBrand.paper : KadenzBrand.cameraBar,
              shape: StadiumBorder(
                side: BorderSide(
                  color: on ? KadenzBrand.paper : KadenzBrand.muted,
                  width: 2,
                ),
              ),
              child: InkWell(
                key: ValueKey('way_${value.wire}'),
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(value),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            SymbolIcon(
                              on
                                  ? Symbol.smallCheck
                                  : value == Direction.leave
                                  ? Symbol.leave
                                  : Symbol.enter,
                              size: 26,
                              color: ink,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              word,
                              textScaler: MediaQuery.textScalerOf(
                                context,
                              ).clamp(maxScaleFactor: 1.5),
                              style: KadenzBrand.display(26, color: ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ColoredBox(
      color: KadenzBrand.cameraScrim,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Row(
          children: [
            side(Direction.enter),
            const SizedBox(width: 12),
            side(Direction.leave),
          ],
        ),
      ),
    );
  }
}

/// Where this phone stands, and the way to change it.
class _PlaceRow extends StatelessWidget {
  const _PlaceRow(this.place, {required this.onChange});

  final Place place;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final name = place.label(l);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Semantics(
          label: l.placeNow(name),
          excludeSemantics: true,
          child: Text(
            name,
            key: ValueKey('place_now_${place.name}'),
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 1.5),
            style: KadenzBrand.display(34, color: KadenzBrand.paper),
          ),
        ),
        FocusRing(
          child: OutlinedButton(
            key: const ValueKey('place_change'),
            onPressed: onChange,
            style: OutlinedButton.styleFrom(
              foregroundColor: KadenzBrand.paper,
              side: const BorderSide(color: KadenzBrand.muted, width: 1.5),
              minimumSize: const Size(64, 48),
              textStyle: KadenzBrand.text(16, weight: FontWeight.w600),
              shape: const StadiumBorder(),
            ),
            child: Text(l.placeChange),
          ),
        ),
      ],
    );
  }
}

/// Starts reading one chip, where the system wants to be asked.
class _ChipButton extends StatelessWidget {
  const _ChipButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FocusRing(
    child: OutlinedButton(
      key: const ValueKey('chip_scan'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: KadenzBrand.cameraBar,
        foregroundColor: KadenzBrand.paper,
        side: const BorderSide(color: KadenzBrand.paper, width: 2),
        minimumSize: const Size(64, 52),
        textStyle: KadenzBrand.text(17, weight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
      child: Text(
        AppLocalizations.of(context)!.chipScan,
        textAlign: TextAlign.center,
      ),
    ),
  );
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
    required this.typedCodes,
    required this.onTorch,
    required this.onSearch,
    required this.onMore,
  });

  final ScanTorch torch;
  final bool online;
  final bool typedCodes;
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
    final search = SearchPill(
      online: online,
      typedCodes: typedCodes,
      onPressed: onSearch,
    );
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

/// The way to a guest without a code. Without a network it says so instead;
/// where the list knows codes, they can still be typed.
class SearchPill extends StatelessWidget {
  const SearchPill({
    super.key,
    required this.online,
    required this.onPressed,
    this.typedCodes = false,
  });

  final bool online;
  final bool typedCodes;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (!online && !typedCodes) {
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
            child: Text(
              online ? l.scannerNameOrCode : l.scannerTypeCode,
              textAlign: TextAlign.center,
            ),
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
    required this.onChip,
  });

  final DoorMachine machine;
  final Answered state;
  final VoidCallback onSearch;
  final VoidCallback? onChip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final verdict = state.outcome.verdict;
    final place = machine.place;
    final passOnly = place != Place.door;
    // After a no, the next step is often the name. Backstage and at the pit
    // the strip says where one stands instead.
    final offerSearch = passOnly
        ? state.outcome.reason == Reason.passEnded
        : verdict.tone == Tone.no || verdict.tone == Tone.already;
    final insideNow = machine.insideNow;
    final counted = insideNow == null
        ? l.countInside(machine.inside)
        : l.countLetIn(machine.inside);
    final way = machine.showWays ? machine.way : null;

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
                        : passOnly
                        ? l.stripNextPass
                        : l.stripNext,
                    textAlign: TextAlign.center,
                    style: KadenzBrand.text(
                      16,
                      weight: FontWeight.w600,
                      color: KadenzBrand.paper,
                    ),
                  ),
                  if (way != null)
                    Center(
                      child: Semantics(
                        label: l.wayNow(
                          way == Direction.leave ? l.wayOut : l.wayIn,
                        ),
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SymbolIcon(
                              way == Direction.leave
                                  ? Symbol.leave
                                  : Symbol.enter,
                              size: 24,
                              color: KadenzBrand.paper,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              (way == Direction.leave ? l.wayOut : l.wayIn)
                                  .toUpperCase(),
                              style: KadenzBrand.display(
                                24,
                                color: KadenzBrand.paper,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (onChip case final onChip?) ...[
                    const SizedBox(height: 8),
                    Center(child: _ChipButton(onPressed: onChip)),
                  ],
                  SizedBox(height: offerSearch && onChip == null ? 20 : 8),
                  if (offerSearch)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 220),
                        child: SearchPill(
                          online: !machine.offline,
                          typedCodes: machine.list.typesCodes,
                          onPressed: onSearch,
                        ),
                      ),
                    )
                  else if (passOnly)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SymbolIcon(
                          place.symbol,
                          size: 34,
                          color: KadenzBrand.paper,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            place.label(l),
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.3),
                            style: KadenzBrand.display(
                              34,
                              color: KadenzBrand.paper,
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    Semantics(
                      label: counted,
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
                              text: counted.replaceFirst(
                                '${machine.inside}',
                                '',
                              ),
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
                    if (insideNow != null)
                      Text(
                        '${l.countInsideNow(insideNow)}. ${l.noteNotForFire}',
                        textAlign: TextAlign.center,
                        style: KadenzBrand.text(15, color: KadenzBrand.paper),
                      ),
                  ],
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
