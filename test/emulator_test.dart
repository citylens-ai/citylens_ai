import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/data/firestore_mappers.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/logic/geo.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../tool/emulator/emulator_api.dart' as api;
import '../tool/emulator/seed_data.dart';

/// The type the app reads from Firestore for each plain Dart value.
Map<String, Object?> _asFirestore(Map<String, Object?> data) => {
  for (final MapEntry(:key, :value) in data.entries)
    key: switch (value) {
      final DateTime v => Timestamp.fromDate(v),
      final Uint8List v => Blob(v),
      _ => value,
    },
};

LatLng _position(Issue issue) => LatLng(issue.lat, issue.lng);

void main() {
  final now = DateTime.utc(2027, 1, 1, 12);
  final documents = buildSeedDocuments(now);

  Map<String, Map<String, Object?>> collection(String name) => {
    for (final document in documents)
      if (document.path.startsWith('$name/'))
        document.path.split('/').last: _asFirestore(document.data),
  };

  group('settings agree', () {
    final emulators =
        (jsonDecode(File('firebase.json').readAsStringSync())
                as Map)['emulators']
            as Map;

    test('project and ports: app, scripts and firebase.json', () {
      expect(api.projectId, emulatorProjectId);
      expect(api.authPort, authEmulatorPort);
      expect(api.firestorePort, firestoreEmulatorPort);
      expect((emulators['auth'] as Map)['port'], authEmulatorPort);
      expect((emulators['firestore'] as Map)['port'], firestoreEmulatorPort);
      expect((emulators['ui'] as Map)['port'], api.uiPort);
      expect(
        File('tool/emulator/start.ps1').readAsStringSync(),
        contains("'--project', '$emulatorProjectId'"),
      );
    });

    test('every emulator listens on 127.0.0.1 only', () {
      for (final name in ['auth', 'firestore', 'ui', 'hub', 'logging']) {
        expect((emulators[name] as Map)['host'], '127.0.0.1', reason: name);
      }
    });
  });

  group('the seed script refuses', () {
    Map<String, Object?> config(String project, [String host = api.host]) => {
      'projectId': project,
      'auth': {'host': host, 'port': api.authPort},
      'firestore': {'host': host, 'port': api.firestorePort},
    };

    test('any project except the demo one', () {
      expect(
        () => api.checkEmulatorConfig(config(api.projectId)),
        returnsNormally,
      );
      expect(
        () => api.checkEmulatorConfig(config('citylens-338cc')),
        throwsStateError,
      );
      expect(() => api.checkEmulatorConfig(null), throwsStateError);
    });

    test('another host, or a missing emulator', () {
      expect(
        () => api.checkEmulatorConfig(config(api.projectId, '0.0.0.0')),
        throwsStateError,
      );
      expect(
        () => api.checkEmulatorConfig({'projectId': api.projectId}),
        throwsStateError,
      );
    });
  });

  group('seed data', () {
    final issues = collection('issues')
        .map((id, data) => MapEntry(id, issueFromFirestore(id, data)));

    test('is read by the real mappers, and the links are right', () {
      final photos = collection('photos')
          .map((id, data) => MapEntry(id, photoFromFirestore(id, data)));
      final reports = collection('reports');
      final closures = collection('issueClosures');

      expect(issues, hasLength(seedIssues.length));
      for (final issue in issues.values) {
        expect(photos[issue.photoId]!.issueId, issue.id);
        expect(issue.descriptionHe.length, lessThanOrEqualTo(120));
        expect(
          closures.containsKey(issue.id),
          issue.status == IssueStatus.fixed,
        );
      }
      reports.forEach((id, data) {
        final report = reportFromFirestore(id, data);
        expect(issues[report.issueId]!.photoId, report.photoId);
        expect(report.userId, seedResident.uid);
      });
      closures.forEach((id, data) => issueClosureFromFirestore(id, data));
    });

    test('has one user of each role, and a second resident', () {
      expect(
        collection('users').values.map((d) => UserRole.fromName(d['role'])),
        // The second one joins an issue of the first one (SF-9).
        unorderedEquals([...UserRole.values, UserRole.resident]),
      );
    });

    // FR-9: same type, open issue, up to 30 m.
    test('has duplicates just inside and just outside 30 m', () {
      final base = issues['seed-dup-base']!;
      double metres(String id) =>
          haversineMeters(_position(base), _position(issues[id]!));
      expect(metres('seed-dup-near'), closeTo(12, 0.1));
      expect(metres('seed-dup-inside'), closeTo(29.5, 0.1));
      expect(metres('seed-dup-outside'), closeTo(30.5, 0.1));

      final merged = issues.values.where(
        (issue) =>
            issue.id != base.id &&
            issue.type == base.type &&
            issue.status != IssueStatus.fixed &&
            haversineMeters(_position(base), _position(issue)) <= 30,
      );
      expect(merged.map((issue) => issue.id), {
        'seed-dup-near',
        'seed-dup-inside',
      });
    });
  });
}
