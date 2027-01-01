/// A cell of the coverage map (SF-15, FR-37): an area of about 130 x 150 m
/// and when a drive last passed it. Nothing about who drove.
class CoverageCell {
  const CoverageCell({required this.geohash, required this.lastScannedAt});

  final String geohash;
  final DateTime lastScannedAt;
}

/// The areas were not saved because this account may not do that. Trying again
/// changes nothing.
class CoverageRefused implements Exception {
  const CoverageRefused();
}

abstract class CoverageRepository {
  /// All cells that a drive ever passed, now and after every change. Only a
  /// manager may read them.
  Stream<List<CoverageCell>> watchCells();

  /// Saves that [cells] were scanned now, by the time of the server. It needs
  /// a connection and throws without one: a write that waits on the phone
  /// would say "scanned now" days later.
  Future<void> saveScanned(Set<String> cells);
}
