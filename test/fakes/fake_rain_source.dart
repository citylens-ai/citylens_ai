import 'package:citylens_ai/features/priority/rain_source.dart';

/// [RainSource] for tests: returns [mm] (null: unknown), or throws [error].
class FakeRainSource implements RainSource {
  FakeRainSource({this.mm, this.error});

  double? mm;
  Object? error;
  int calls = 0;

  @override
  Future<double?> next24HoursMm() async {
    calls++;
    final error = this.error;
    if (error != null) throw error;
    return mm;
  }
}
