import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/door_way.dart';
import '../theme/brand.dart';
import '../widgets/controls.dart';
import '../widgets/focus_ring.dart';
import '../widgets/symbols.dart';
import '../widgets/type.dart';
import 'scanner_status_labels.dart';

/// "Front or back?": asked once for an event that has passes, and again from
/// "Change" in the header of the scanner.
class PlaceChoice extends StatelessWidget {
  const PlaceChoice({
    super.key,
    required this.current,
    required this.onBack,
    required this.onChosen,
  });

  /// Null while nothing has been chosen yet.
  final Place? current;
  final VoidCallback onBack;
  final ValueChanged<Place> onChosen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ColoredBox(
      color: KadenzBrand.ink,
      child: DoorPage(
        top: [
          BackLink(l.back, onPressed: onBack),
          const SizedBox(height: 12),
          Headline(l.placeHeadline, live: true),
          const SizedBox(height: 8),
          Text(
            l.placeLead,
            style: KadenzBrand.text(17, color: KadenzBrand.soft),
          ),
          const SizedBox(height: 20),
          for (final place in Place.values) ...[
            _PlaceCard(
              place: place,
              hint: place == Place.door ? l.placeDoorHint : l.placePassHint,
              selected: place == current,
              onTap: () => onChosen(place),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final Place place;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final name = place.label(l);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name. $hint.',
      onTap: onTap,
      child: FocusRing(
        child: Material(
          color: KadenzBrand.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? KadenzBrand.paper : KadenzBrand.cardBorder,
              width: selected ? 3 : 1.5,
            ),
          ),
          child: InkWell(
            key: ValueKey('place_${place.name}'),
            excludeFromSemantics: true,
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    SymbolIcon(
                      place.symbol,
                      size: 36,
                      color: KadenzBrand.paper,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Headline(name, size: 30),
                          Text(
                            hint,
                            style: KadenzBrand.text(
                              15,
                              color: KadenzBrand.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 8),
                      const SymbolIcon(
                        Symbol.smallCheck,
                        color: KadenzBrand.paper,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
