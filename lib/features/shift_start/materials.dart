// What the crew takes along for the tasks of the route (SF-26, FR-44): the
// MaterialType table of the PRD and the sum over the route.
//
// Pure Dart: no Flutter and no texts. The quantities are careful estimates of
// the team, not measurements. Change them here; the test of the table checks
// only that the sums follow it.

import '../../models/issue.dart';

/// How a material is counted.
enum MaterialUnit { bag25kg, litre, piece, pair }

/// Everything the table can ask for. [code] is saved on the phone for the
/// "taken" marks, so it must never change.
enum CrewMaterial {
  coldAsphalt('cold_asphalt', MaterialUnit.bag25kg),
  bitumenPrimer('bitumen_primer', MaterialUnit.litre),
  streetBulb('street_bulb', MaterialUnit.piece),
  lampFuse('lamp_fuse', MaterialUnit.piece),
  wasteBags('waste_bags', MaterialUnit.piece),
  disposableGloves('disposable_gloves', MaterialUnit.pair),
  pavingStones('paving_stones', MaterialUnit.piece),
  beddingSand('bedding_sand', MaterialUnit.bag25kg),
  concreteMix('concrete_mix', MaterialUnit.bag25kg);

  const CrewMaterial(this.code, this.unit);

  final String code;
  final MaterialUnit unit;

  static CrewMaterial? fromCode(Object? code) {
    for (final material in values) {
      if (material.code == code) return material;
    }
    return null;
  }
}

/// The quantity of each material for ONE task of each type. The unit is in
/// [CrewMaterial]. Tools (ladder, shovel) are not here: they are taken once,
/// not once per task.
const Map<IssueType, Map<CrewMaterial, int>> materialsPerTask = {
  IssueType.pothole: {
    // A hole of 50 x 50 x 5 cm needs about 27 kg, so two bags of 25 kg.
    CrewMaterial.coldAsphalt: 2,
    // To paint the edges of the hole, so that the asphalt holds.
    CrewMaterial.bitumenPrimer: 1,
  },
  IssueType.brokenLight: {
    // One lamp head has one bulb.
    CrewMaterial.streetBulb: 1,
    // A fuse often burns together with the bulb.
    CrewMaterial.lampFuse: 1,
  },
  IssueType.waste: {
    // Large strong bags for one small pile; bulky waste needs a truck anyway.
    CrewMaterial.wasteBags: 5,
    // One worker, one pair for each pile.
    CrewMaterial.disposableGloves: 1,
  },
  IssueType.brokenSidewalk: {
    // About 0.2 square metres of small paving stones (about 50 in one).
    CrewMaterial.pavingStones: 10,
    // A new layer of sand under the stones.
    CrewMaterial.beddingSand: 1,
    // To fix a loose edge.
    CrewMaterial.concreteMix: 1,
  },
  // "Other" can be anything, so nothing is added (US-20).
  IssueType.other: {},
};

/// One line of the list: [quantity] for [tasks] tasks of [type].
class MaterialNeed {
  const MaterialNeed({
    required this.material,
    required this.quantity,
    required this.type,
    required this.tasks,
  });

  final CrewMaterial material;
  final int quantity;
  final IssueType type;
  final int tasks;
}

/// The list for the tasks of a route, in the order of the table. Each material
/// belongs to one type of task, so every material is there once.
List<MaterialNeed> materialsFor(Iterable<IssueType> tasks) {
  final count = <IssueType, int>{};
  for (final type in tasks) {
    count[type] = (count[type] ?? 0) + 1;
  }
  return [
    for (final MapEntry(key: type, value: table) in materialsPerTask.entries)
      if (count[type] case final tasks?)
        for (final MapEntry(key: material, value: perTask) in table.entries)
          MaterialNeed(
            material: material,
            quantity: perTask * tasks,
            type: type,
            tasks: tasks,
          ),
  ];
}

/// How many of [tasks] have no list of materials (type "other").
int tasksWithoutMaterials(Iterable<IssueType> tasks) =>
    tasks.where((type) => materialsPerTask[type]!.isEmpty).length;
