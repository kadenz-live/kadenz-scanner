import 'dart:async';

import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/brand.dart';
import 'event_picker_screen.dart';
import 'login_screen.dart';

typedef SplashRouteBuilder = Widget Function(AuthService auth);

/// First screen on app launch. Renders the Kadenz wordmark on the logo's
/// ground for at least [minDisplay] (so the native splash-to-Flutter
/// transition reads as one coherent moment) while it resolves the stored
/// session, then pushes the event picker, the login screen, or the sign-in of
/// an ended session. [loggedInBuilder] / [loggedOutBuilder] are injectable for
/// tests.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.authService,
    this.services,
    this.loggedInBuilder,
    this.loggedOutBuilder,
    this.minDisplay = const Duration(milliseconds: 700),
  });

  final AuthService authService;
  final AppServices? services;
  final SplashRouteBuilder? loggedInBuilder;
  final SplashRouteBuilder? loggedOutBuilder;
  final Duration minDisplay;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _minDisplayTimer;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    unawaited(_pulse.repeat(reverse: true));
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    // Wrap the min-display delay in a cancellable Timer so dispose() can tear
    // it down without leaking a pending Future into the test runtime.
    final minDelay = Completer<void>();
    _minDisplayTimer = Timer(widget.minDisplay, () {
      if (!minDelay.isCompleted) minDelay.complete();
    });

    // Also where nobody is signed in any more.
    await widget.services?.dropSpentLists();
    final user = await widget.authService.currentUser();
    final token = await widget.authService.token();
    final ends = token == null
        ? null
        : await widget.authService.sessionEndsAt();
    await minDelay.future;
    if (!mounted) return;

    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              _next(signedIn: user != null && token != null, ends: ends),
        ),
      ),
    );
  }

  Widget _next({required bool signedIn, DateTime? ends}) {
    final services = widget.services ?? AppServices(auth: widget.authService);
    final builder = signedIn ? widget.loggedInBuilder : widget.loggedOutBuilder;
    if (signedIn && ends != null && !ends.isAfter(services.clock())) {
      return LoginScreen(
        services: services,
        relogin: true,
        onSignedIn: (context) => openEventPicker(context, services),
      );
    }
    if (builder != null) return builder(widget.authService);
    return signedIn
        ? EventPickerScreen(services: services)
        : LoginScreen(services: services);
  }

  @override
  void dispose() {
    _minDisplayTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: KadenzBrand.logoGround,
      body: Semantics(
        label: AppLocalizations.of(context)!.splashLabel,
        child: Center(
          child: FadeTransition(
            key: const ValueKey('kadenz_splash_pulse'),
            opacity: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1.0)
                : Tween<double>(begin: 0.55, end: 1.0).animate(
                    CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                  ),
            child: Image.asset(
              'assets/brand/wordmark.png',
              width: 280,
              fit: BoxFit.contain,
              semanticLabel: 'Kadenz',
            ),
          ),
        ),
      ),
    );
  }
}
