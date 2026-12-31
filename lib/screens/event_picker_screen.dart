import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_services.dart';
import '../l10n/app_localizations.dart';
import '../models/reconcile_result.dart';
import '../models/scanner_event.dart';
import '../services/api_service.dart';
import '../services/offline_controller.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/type.dart';
import 'conflict_list_screen.dart';
import 'login_screen.dart';
import 'no_door_view.dart';
import 'scanner_screen.dart';
import 'scanner_status_labels.dart';
import 'session_warning_screen.dart';

void openEventPicker(BuildContext context, AppServices services) {
  unawaited(
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => EventPickerScreen(services: services),
      ),
      (_) => false,
    ),
  );
}

enum _Trouble { noNetwork, noAnswer }

/// "Where are you today?" There is no "any event": a door is always one
/// event's door.
class EventPickerScreen extends StatefulWidget {
  const EventPickerScreen({super.key, required this.services});

  final AppServices services;

  /// A sign-in would end in the middle of the door within this time of the
  /// start.
  static const Duration doorLength = Duration(hours: 4);

  @override
  State<EventPickerScreen> createState() => _EventPickerScreenState();
}

class _EventPickerScreenState extends State<EventPickerScreen> {
  List<ScannerEvent>? _events;
  _Trouble? _trouble;
  bool _noAccess = false;
  bool _busy = true;
  bool _first = true;

  /// The last door was closed to this account.
  bool _closedToUs = false;
  String _email = '';

  AppServices get _services => widget.services;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _trouble = null;
    });
    final user = await _services.auth.currentUser();
    _email = user?.email ?? '';
    try {
      final events = await _services.api.events();
      if (!mounted) return;
      setState(() {
        _events = events;
        _noAccess = false;
        _busy = false;
      });
      await _remember(events);
      await _sendWaiting();
      await _purgeEnded(events);
      _skipIfOnlyOne(events);
    } on SessionEndedException {
      if (mounted) await _signInAgain(then: _load);
    } on ForbiddenException {
      if (!mounted) return;
      setState(() {
        _noAccess = true;
        _busy = false;
      });
      await _sendWaiting();
    } catch (e) {
      final stored = await _stored();
      if (!mounted) return;
      setState(() {
        _events = stored.isEmpty ? _events : stored;
        _trouble = e is NoNetworkException
            ? _Trouble.noNetwork
            : _Trouble.noAnswer;
        _busy = false;
      });
    }
  }

  Future<void> _remember(List<ScannerEvent> events) async {
    try {
      await _services.store.noteEventStarts({
        for (final e in events) e.id: e.startsAt,
      });
      await _services.store.saveEvents([
        for (final e in events)
          {
            'id': e.id,
            'title': e.title,
            'starts_at': e.startsAt.toIso8601String(),
            'venue': e.venue,
            'tickets_total': e.ticketsTotal,
            'tickets_used': e.ticketsUsed,
          },
      ]);
    } catch (_) {
      // Only a convenience for the next start without a network.
    }
  }

  /// An event is over once its day has passed and the server no longer names
  /// it.
  Future<void> _purgeEnded(List<ScannerEvent> events) async {
    final today = _Groups.day(_services.clock());
    try {
      await _services.store.purgeEnded(
        listed: {for (final e in events) e.id},
        isOver: (start) => _Groups.day(start.toLocal()).isBefore(today),
      );
    } catch (_) {
      // Next time.
    }
  }

  Future<List<ScannerEvent>> _stored() async {
    try {
      return (await _services.store.loadEvents())
          .map(ScannerEvent.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Entries still on the phone, for whichever event, go out first.
  Future<void> _sendWaiting() async {
    try {
      final waiting = await _services.store.eventsWithQueue();
      if (waiting.isEmpty) return;
      final deviceId = await _services.auth.deviceId();
      for (final eventId in waiting) {
        final list = OfflineController(
          api: _services.api,
          eventId: eventId,
          deviceId: deviceId,
          store: _services.store,
        );
        final ReconcileResult result;
        try {
          result = await list.reconcile();
        } on ForbiddenException {
          // This door is closed to the account; the others still send.
          await _services.store.dropList(eventId);
          continue;
        }
        if (result.hasConflicts && mounted) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ConflictListScreen(result: result),
            ),
          );
        }
      }
    } catch (_) {
      // Stays on the phone for the next time.
    }
  }

  void _skipIfOnlyOne(List<ScannerEvent> events) {
    if (!_first || !mounted) return;
    _first = false;
    final groups = _Groups(events, _services.clock());
    if (groups.today.length == 1 && groups.earlier.isEmpty) {
      unawaited(_open(groups.today.single));
    }
  }

  Future<void> _open(ScannerEvent event) async {
    _first = false;
    if (_closedToUs) setState(() => _closedToUs = false);
    final now = _services.clock();
    final start = event.startsAt.toLocal();
    final ends = await _services.auth.sessionEndsAt();
    if (!mounted) return;
    final from = start.isAfter(now) ? start : now;
    if (ends != null &&
        _Groups.day(start).compareTo(_Groups.day(now)) <= 0 &&
        ends.isBefore(from.add(EventPickerScreen.doorLength))) {
      final again = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => SessionWarningScreen(endsAt: ends),
        ),
      );
      if (again == null || !mounted) return;
      if (again) await _signInAgain();
      if (!mounted) return;
    }
    final left = await Navigator.of(context).push<ScannerExit>(
      MaterialPageRoute<ScannerExit>(
        builder: (_) => ScannerScreen(services: _services, event: event),
      ),
    );
    if (!mounted) return;
    if (left == ScannerExit.signOut) {
      await _signOut();
    } else {
      if (left == ScannerExit.noAccess) setState(() => _closedToUs = true);
      await _load();
    }
  }

  Future<void> _signInAgain({Future<void> Function()? then}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(
          services: _services,
          relogin: true,
          onSignedIn: (context) => Navigator.pop(context),
        ),
      ),
    );
    if (mounted && then != null) await then();
  }

  Future<void> _signOut() async {
    await _services.signOut();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(services: _services),
        ),
        (_) => false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final events = _events;

    if (_noAccess ||
        (!_busy && _trouble == null && events != null && events.isEmpty)) {
      return Scaffold(
        body: NoDoorView(
          email: _email,
          busy: _busy,
          onReload: () => unawaited(_load()),
          onSignOut: () => unawaited(_signOut()),
        ),
      );
    }

    final trouble = switch (_trouble) {
      null => null,
      _Trouble.noNetwork =>
        (events?.isNotEmpty ?? false) ? l.eventsStored : l.eventsNoNetwork,
      _Trouble.noAnswer => l.eventsNoAnswer,
    };
    final now = _services.clock();
    final groups = _Groups(events ?? const [], now);

    return Scaffold(
      body: DoorPage(
        top: [
          const SizedBox(height: 6),
          Headline(l.eventsHeadline),
          if (_closedToUs) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                l.detailNotAllowed,
                style: KadenzBrand.text(17, weight: FontWeight.w600),
              ),
            ),
          ],
          if (trouble != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                trouble,
                style: KadenzBrand.text(17, weight: FontWeight.w600),
              ),
            ),
          ],
          if (_busy && events == null)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: CircularProgressIndicator(semanticsLabel: l.loading),
              ),
            ),
          if (groups.earlier.isNotEmpty) ...[
            _Label(l.eventsEarlier),
            for (final e in groups.earlier)
              _Card(e, onTap: () => unawaited(_open(e))),
          ],
          if (groups.today.isNotEmpty) ...[
            _Label(
              l.eventsToday(DateFormat(l.dateLong, l.localeName).format(now)),
            ),
            for (final e in groups.today)
              _Card(e, onTap: () => unawaited(_open(e))),
          ],
          if (groups.later.isNotEmpty) ...[
            _Label(l.eventsLater),
            for (final e in groups.later)
              _Row(e, onTap: () => unawaited(_open(e))),
          ],
        ],
        bottom: [
          const SizedBox(height: 16),
          if (_trouble != null)
            PrimaryButton(
              l.eventsReload,
              onPressed: () => unawaited(_load()),
              busy: _busy,
            ),
          LinkButton(l.signOut, onPressed: () => unawaited(_signOut())),
        ],
      ),
    );
  }
}

/// Events by the phone's calendar day.
class _Groups {
  _Groups(List<ScannerEvent> events, DateTime now) {
    final sorted = [...events]
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    for (final e in sorted) {
      final order = day(e.startsAt.toLocal()).compareTo(day(now));
      (order < 0
              ? earlier
              : order > 0
              ? later
              : today)
          .add(e);
    }
  }

  final List<ScannerEvent> earlier = [];
  final List<ScannerEvent> today = [];
  final List<ScannerEvent> later = [];

  static DateTime day(DateTime t) => DateTime(t.year, t.month, t.day);
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22),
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

class _Card extends StatelessWidget {
  const _Card(this.event, {required this.onTap});

  final ScannerEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final time = clockTime(event.startsAt, l.localeName);
    final venue = event.venue;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: FocusRing(
            radius: 12,
            child: Material(
              color: KadenzBrand.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(
                  color: KadenzBrand.cardBorder,
                  width: 1.5,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, box) {
                          final style = KadenzBrand.display(36, height: 1.25);
                          var size = MediaQuery.textScalerOf(context).scale(36);
                          for (final word in event.title.split(' ')) {
                            size = fitSize(word, style, box.maxWidth, size);
                          }
                          return Text(
                            event.title,
                            textScaler: TextScaler.noScaling,
                            style: style.copyWith(fontSize: size),
                          );
                        },
                      ),
                      Text(
                        venue == null
                            ? l.eventTime(time)
                            : l.eventVenueTime(venue, time),
                        style: KadenzBrand.text(17, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.eventTickets(event.ticketsTotal),
                        style: KadenzBrand.text(15, color: KadenzBrand.muted),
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

class _Row extends StatelessWidget {
  const _Row(this.event, {required this.onTap});

  final ScannerEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final date = DateFormat(
      l.dateShort,
      l.localeName,
    ).format(event.startsAt.toLocal());
    final venue = event.venue;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: FocusRing(
          radius: 4,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: KadenzBrand.cardBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    event.title,
                    style: KadenzBrand.text(17, weight: FontWeight.w600),
                  ),
                  Text(
                    venue == null ? date : '$date, $venue',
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
}
