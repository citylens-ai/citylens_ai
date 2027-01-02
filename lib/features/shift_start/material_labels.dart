import '../../l10n/app_localizations.dart';
import 'materials.dart';

extension CrewMaterialLabel on CrewMaterial {
  String label(AppLocalizations l10n) => switch (this) {
    CrewMaterial.coldAsphalt => l10n.materialColdAsphalt,
    CrewMaterial.bitumenPrimer => l10n.materialBitumenPrimer,
    CrewMaterial.streetBulb => l10n.materialStreetBulb,
    CrewMaterial.lampFuse => l10n.materialLampFuse,
    CrewMaterial.wasteBags => l10n.materialWasteBags,
    CrewMaterial.disposableGloves => l10n.materialDisposableGloves,
    CrewMaterial.pavingStones => l10n.materialPavingStones,
    CrewMaterial.beddingSand => l10n.materialBeddingSand,
    CrewMaterial.concreteMix => l10n.materialConcreteMix,
  };
}

extension MaterialUnitLabel on MaterialUnit {
  /// "2 bags of 25 kg".
  String quantity(AppLocalizations l10n, int count) => switch (this) {
    MaterialUnit.bag25kg => l10n.unitBag25kg(count),
    MaterialUnit.litre => l10n.unitLitre(count),
    MaterialUnit.piece => l10n.unitPiece(count),
    MaterialUnit.pair => l10n.unitPair(count),
  };
}
