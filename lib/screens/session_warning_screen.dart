import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/type.dart';
import 'scanner_status_labels.dart';

/// Shown before the door opens when the session would end in the middle of it.
/// Pops true for "sign in again now".
class SessionWarningScreen extends StatelessWidget {
  const SessionWarningScreen({super.key, required this.endsAt});

  final DateTime endsAt;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: DoorPage(
        top: [
          const SizedBox(height: 26),
          Headline(l.sessionHeadline),
          const SizedBox(height: 16),
          Text(
            l.sessionBody(clockTime(endsAt, l.localeName)),
            style: KadenzBrand.text(17, color: KadenzBrand.soft),
          ),
        ],
        bottom: [
          const SizedBox(height: 24),
          PrimaryButton(
            l.sessionNow,
            onPressed: () => Navigator.pop(context, true),
          ),
          LinkButton(
            l.sessionLater,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}
