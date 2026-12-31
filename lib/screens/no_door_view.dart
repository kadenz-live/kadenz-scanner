import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/type.dart';

/// Signed in, but down for no door: says whom to ask and what to tell them.
class NoDoorView extends StatelessWidget {
  const NoDoorView({
    super.key,
    required this.email,
    required this.onReload,
    required this.onSignOut,
    this.busy = false,
  });

  final String email;
  final VoidCallback onReload;
  final VoidCallback onSignOut;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final address = KadenzBrand.display(34, color: KadenzBrand.onPaper);
    return DoorPage(
      top: [
        Headline(l.eventsNoneHeadline, live: true),
        const SizedBox(height: 16),
        Text(
          l.eventsNoneBody,
          style: KadenzBrand.text(17, color: KadenzBrand.soft),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: BoxDecoration(
            color: KadenzBrand.paper,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.eventsNoneTell,
                style: KadenzBrand.text(15, color: const Color(0xFF5A564D)),
              ),
              // The whole address on one line: it gets read out or typed.
              LayoutBuilder(
                builder: (context, box) => Text(
                  email,
                  textScaler: TextScaler.noScaling,
                  style: address.copyWith(
                    fontSize: fitSize(
                      email,
                      address,
                      box.maxWidth,
                      MediaQuery.textScalerOf(context).scale(34),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      bottom: [
        const SizedBox(height: 24),
        PrimaryButton(l.eventsReload, onPressed: onReload, busy: busy),
        LinkButton(l.signOut, onPressed: onSignOut),
      ],
    );
  }
}
