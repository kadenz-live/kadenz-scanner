import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_services.dart';
import 'dev/dev_flags.dart';
import 'dev/fake_services.dart';
import 'l10n/app_localizations.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'theme/brand.dart';
import 'widgets/privacy_cover.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(fontLicences);
  if (!AuthService.isAllowedServerAddress(AuthService.serverAddress)) {
    runApp(const RefusedBuildApp());
    return;
  }
  final services = kUseFakeServer
      ? fakeServices()
      : AppServices(auth: AuthService());
  // There is no screen for a server address any more. One stored by an older
  // version could never be changed again, so it is dropped.
  try {
    await services.auth.clearStoredBaseUrl();
  } catch (_) {
    // Storage not available yet; the app starts anyway.
  }
  runApp(KadenzScannerApp(services: services));
}

/// The SIL Open Font License of the two bundled typefaces.
Stream<LicenseEntry> fontLicences() async* {
  for (final family in const ['Antonio', 'Inter']) {
    yield LicenseEntryWithLineBreaks([
      family,
    ], await rootBundle.loadString('assets/fonts/$family-OFL.txt'));
  }
}

class KadenzScannerApp extends StatelessWidget {
  const KadenzScannerApp({super.key, required this.services});

  final AppServices services;

  /// Text follows the phone's setting up to twice the size.
  static const double maxTextScale = 2;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kadenz Scanner',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('de'), Locale('en')],
      localeResolutionCallback: (locale, supported) {
        if (locale != null) {
          for (final s in supported) {
            if (s.languageCode == locale.languageCode) return s;
          }
        }
        return const Locale('de');
      },
      theme: KadenzBrand.theme(),
      builder: (context, child) => PrivacyCover(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: maxTextScale,
          child: child!,
        ),
      ),
      home: SplashScreen(authService: services.auth, services: services),
    );
  }
}

/// All a release build shows if its server address is not https. It sends
/// nothing.
class RefusedBuildApp extends StatelessWidget {
  const RefusedBuildApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kadenz Scanner',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: KadenzBrand.theme(),
    home: Builder(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppLocalizations.of(context)!.buildRefused,
                textAlign: TextAlign.center,
                style: KadenzBrand.text(20, weight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
