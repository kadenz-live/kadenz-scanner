import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/reconcile_result.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/type.dart';
import 'scanner_status_labels.dart';

/// What came of the entries that waited on the phone, where not all of them
/// went through: times, the end of the ticket code, no names. Nothing here
/// needs doing at the door.
class ConflictListScreen extends StatelessWidget {
  const ConflictListScreen({super.key, required this.result});

  final ReconcileResult result;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final doubles = result.conflicts
        .where((c) => c.reason == 'already_used')
        .length;
    final refused = result.conflictCount - doubles;

    return Scaffold(
      body: DoorPage(
        top: [
          const SizedBox(height: 14),
          Headline(
            [
              if (result.acceptedCount > 0)
                l.doublesPassed(result.acceptedCount),
              if (doubles > 0) l.doublesDouble(doubles),
              if (refused > 0) l.doublesRefused(refused),
            ].join('\n'),
            size: 42,
          ),
          const SizedBox(height: 16),
          if (doubles > 0)
            Text(
              l.doublesBody,
              style: KadenzBrand.text(17, color: KadenzBrand.soft),
            ),
          if (refused > 0)
            Text(
              l.doublesRefusedBody,
              style: KadenzBrand.text(17, color: KadenzBrand.soft),
            ),
          const SizedBox(height: 8),
          for (final conflict in result.conflicts) _ConflictRow(conflict),
        ],
        bottom: [
          const SizedBox(height: 20),
          PrimaryButton(
            l.keepScanning,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _ConflictRow extends StatelessWidget {
  const _ConflictRow(this.conflict);

  final ReconcileConflict conflict;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    // Not every scan gets its code back: one by a chip does not.
    final code = conflict.ticketCode;
    final suffix = code == null || code.length <= 3
        ? code
        : code.substring(code.length - 3);
    final elsewhere = conflict.alreadyCheckedInAt;
    final here = conflict.scannedAt;
    final style = KadenzBrand.text(17);
    final reason = switch (conflict.reason) {
      'already_used' => null,
      'not_eligible' => l.reasonNotEligible,
      'door_closed' => l.reasonDoorClosed,
      'unknown' => l.reasonUnknown,
      // Somebody had a good ticket; only the chip had ended by then.
      'chip_ended' => l.reasonChipEnded,
      _ => l.reasonOther,
    };

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: KadenzBrand.cardBorder)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The joiner keeps the line from breaking after the ellipsis.
            Headline(
              suffix == null
                  ? l.doublesTicketPlain
                  : l.doublesTicket('\u2060${suffix.toUpperCase()}'),
              size: 32,
            ),
            if (reason != null) Text(reason, style: style),
            if (elsewhere != null)
              Text(
                l.doublesOtherPhone(clockTime(elsewhere, l.localeName)),
                style: style,
              ),
            if (here != null)
              Text(l.doublesHere(clockTime(here, l.localeName)), style: style),
          ],
        ),
      ),
    );
  }
}
