import 'dart:convert';

import 'materials.dart';

/// A forgotten shift ends by itself this long after its start.
const Duration maxShift = Duration(hours: 16);

/// An open shift of one worker (SF-26, FR-44). It lives only on the phone: when
/// it was opened, and what was marked as taken. It is not a record of working
/// hours, and nobody else can see it (NFR-20).
class CrewShift {
  const CrewShift({required this.startedAt, this.taken = const {}});

  final DateTime startedAt;

  /// The quantity that was needed when the worker marked the material.
  final Map<CrewMaterial, int> taken;

  /// A start in the future means that the clock was changed: no shift.
  bool isActiveAt(DateTime now) =>
      !startedAt.isAfter(now) && now.difference(startedAt) < maxShift;

  /// False again when the route grew and the quantity is not enough any more.
  bool hasTaken(MaterialNeed need) =>
      (taken[need.material] ?? 0) >= need.quantity;

  CrewShift withTaken(MaterialNeed need, {required bool isTaken}) => CrewShift(
    startedAt: startedAt,
    taken: {
      for (final MapEntry(:key, :value) in taken.entries)
        if (key != need.material) key: value,
      if (isTaken) need.material: need.quantity,
    },
  );

  // Milliseconds in UTC, so summer time and time zones change nothing.
  String encode() => jsonEncode({
    'startedAt': startedAt.millisecondsSinceEpoch,
    'taken': {
      for (final MapEntry(:key, :value) in taken.entries) key.code: value,
    },
  });

  /// Null when [saved] is damaged: then there is no shift.
  static CrewShift? decode(String saved) {
    try {
      if (jsonDecode(saved) case {
        'startedAt': final int startedAt,
        'taken': final Map<String, dynamic> taken,
      }) {
        return CrewShift(
          startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt),
          taken: {
            for (final MapEntry(:key, :value) in taken.entries)
              if (value is int) ?CrewMaterial.fromCode(key): value,
          },
        );
      }
    } catch (_) {
      // Not JSON, or a time that is out of range.
    }
    return null;
  }
}
