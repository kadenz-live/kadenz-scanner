/// Which way somebody goes through the door.
enum Direction {
  enter('in'),
  leave('out');

  const Direction(this.wire);
  final String wire;

  static Direction fromWire(Object? value) =>
      value == leave.wire ? leave : enter;
}

/// Where the phone stands. Only events with passes know more than the door.
enum Place {
  door,
  backstage,
  pit;

  static Place fromWire(Object? value) =>
      values.firstWhere((p) => p.name == value, orElse: () => door);
}

/// How somebody who went out gets back in, as the host chose it.
enum Reentry {
  /// Scanned out and in again.
  scan,

  /// A stamp on the hand, given at the exit. Nobody is scanned out.
  stamp,

  /// Nobody comes back in.
  none;

  static Reentry? fromWire(Object? value) {
    for (final r in values) {
      if (r.name == value) return r;
    }
    return null;
  }
}
