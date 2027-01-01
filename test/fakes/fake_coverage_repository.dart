import 'dart:async';

import 'package:citylens_ai/features/coverage/coverage_repository.dart';

/// The coverage map in memory. Like Firestore, a new listener gets the cells
/// at once.
class FakeCoverageRepository implements CoverageRepository {
  FakeCoverageRepository([this.cells = const []]);

  List<CoverageCell> cells;

  /// Every successful write.
  final List<Set<String>> saved = [];
  int tries = 0;

  /// When set, [saveScanned] throws it.
  Object? problem;

  /// When set, [watchCells] ends with it.
  Object? readProblem;
  int listeners = 0;

  late final StreamController<List<CoverageCell>> _changes =
      StreamController.broadcast();

  void show(List<CoverageCell> newCells) => _changes.add(cells = newCells);

  @override
  Stream<List<CoverageCell>> watchCells() {
    late final StreamController<List<CoverageCell>> out;
    StreamSubscription<List<CoverageCell>>? changes;
    out = StreamController(
      onListen: () {
        listeners++;
        if (readProblem case final problem?) {
          out.addError(problem);
          return;
        }
        out.add(cells);
        changes = _changes.stream.listen(out.add);
      },
      onCancel: () {
        listeners--;
        return changes?.cancel();
      },
    );
    return out.stream;
  }

  @override
  Future<void> saveScanned(Set<String> cells) async {
    tries++;
    if (problem case final problem?) throw problem;
    saved.add(cells);
  }
}
