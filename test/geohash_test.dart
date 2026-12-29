import 'package:citylens_ai/features/report/geohash.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('encodeGeohash', () {
    test('matches known reference values', () {
      // Reference values from the original geohash.org examples.
      expect(encodeGeohash(57.64911, 10.40744, precision: 11), 'u4pruydqqvj');
      expect(encodeGeohash(42.6, -5.6, precision: 5), 'ezs42');
      expect(encodeGeohash(0, 0), 's00000000');
    });

    test('default precision is 9 characters', () {
      expect(encodeGeohash(32.7, 35.3), hasLength(issueGeohashPrecision));
      expect(issueGeohashPrecision, 9);
    });

    test('a shorter geohash is a prefix of a longer one', () {
      final long = encodeGeohash(32.70123, 35.30456, precision: 12);
      for (var p = 1; p < 12; p++) {
        expect(
          encodeGeohash(32.70123, 35.30456, precision: p),
          long.substring(0, p),
        );
      }
    });

    test('points about 10 m apart share a 7-character prefix', () {
      final a = encodeGeohash(32.701000, 35.304000);
      final b = encodeGeohash(32.701090, 35.304000); // ~10 m north
      expect(a.substring(0, 7), b.substring(0, 7));
    });

    test('works at the edges of the map', () {
      expect(encodeGeohash(90, 180), 'zzzzzzzzz');
      expect(encodeGeohash(-90, -180), '000000000');
    });

    test('rejects invalid input', () {
      expect(() => encodeGeohash(91, 0), throwsArgumentError);
      expect(() => encodeGeohash(0, -181), throwsArgumentError);
      expect(() => encodeGeohash(double.nan, 0), throwsArgumentError);
      expect(() => encodeGeohash(0, 0, precision: 0), throwsArgumentError);
      expect(() => encodeGeohash(0, 0, precision: 13), throwsArgumentError);
    });
  });
}
