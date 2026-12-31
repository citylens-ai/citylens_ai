import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../models/issue.dart';
import '../report/classification.dart';
import '../report/report_repository.dart';
import '../report/unsent_report_store.dart' show checksumOf, noBackupFolder;
import 'drive_finding.dart';

/// A photo of a drive as it is kept on the phone. Without a [finding] the AI
/// did not check it yet.
typedef KeptPhoto = ({DrivePhoto photo, DriveFinding? finding});

/// Where the photos wait until a worker reviewed them (FR-87). Tests pass one
/// that keeps them in memory.
abstract interface class DriveStore {
  /// Saves the photo, over its older version. Throws when it cannot.
  Future<void> save(String owner, KeptPhoto kept);
  Future<void> delete(String owner, String id);
  Future<List<KeptPhoto>> load(String owner);

  /// Deletes the photos of every account except [owner]; of all of them when
  /// it is null.
  Future<void> deleteOthers(String? owner);
}

/// One file per photo, in one folder per account, in a folder that only this
/// app can read and that is never backed up. Blurred photos only (FR-23).
class DriveFileStore implements DriveStore {
  const DriveFileStore({this.privateFolder = noBackupFolder});

  final Future<Directory> Function() privateFolder;

  Future<Directory> _root() async =>
      Directory('${(await privateFolder()).path}/drive_findings');

  /// The uid becomes a folder name, so it must not contain "/" or "..".
  static String _nameOf(String owner) => base64Url.encode(utf8.encode(owner));

  Future<File> _file(String owner, String id) async =>
      File('${(await _root()).path}/${_nameOf(owner)}/$id.finding');

  @override
  Future<void> save(String owner, KeptPhoto kept) async {
    final file = await _file(owner, kept.photo.ids!.reportId);
    await file.parent.create(recursive: true);
    // First another name, then a rename: a kill or a full disk in the middle
    // never leaves half a file under the real name.
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(encodeKeptPhoto(kept), flush: true);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  @override
  Future<void> delete(String owner, String id) async {
    final file = await _file(owner, id);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<List<KeptPhoto>> load(String owner) async {
    final folder = Directory('${(await _root()).path}/${_nameOf(owner)}');
    if (!await folder.exists()) return const [];
    final found = <KeptPhoto>[];
    await for (final file in folder.list()) {
      if (file is! File) continue;
      try {
        if (!file.path.endsWith('.finding')) {
          await file.delete(); // cut off in the middle of a save
          continue;
        }
        found.add(decodeKeptPhoto(await file.readAsBytes()));
      } on FormatException catch (e) {
        // Damaged, or from a newer version: nobody can review it.
        debugPrint('Deleted a drive photo that cannot be read: $e');
        await file.delete();
      } on FileSystemException catch (e) {
        debugPrint('Could not read a drive photo: $e');
      }
    }
    return found..sort((a, b) => a.photo.takenAt.compareTo(b.photo.takenAt));
  }

  @override
  Future<void> deleteOthers(String? owner) async {
    final root = await _root();
    if (!await root.exists()) return;
    final keep = owner == null ? null : _nameOf(owner);
    await for (final folder in root.list()) {
      final name = folder.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (name != keep) await folder.delete(recursive: true);
    }
  }
}

// ------------------------------------------------------------ file format
//
// 4 bytes   checksum of everything after it
// 1 byte    version
// 4 bytes   length of the text part
// ...       the text part, JSON
// ...       the blurred photo, JPEG

const int _version = 1;
const int _headerLength = 9;

@visibleForTesting
Uint8List encodeKeptPhoto(KeptPhoto kept) {
  final (:photo, :finding) = kept;
  final ids = photo.ids!;
  final suggestion = finding?.suggestion;
  final text = utf8.encode(
    jsonEncode({
      'reportId': ids.reportId,
      'issueId': ids.issueId,
      'photoId': ids.photoId,
      'takenAt': photo.takenAt.millisecondsSinceEpoch,
      'point': _encodePoint(photo.point),
      'accuracy': photo.accuracyMeters,
      'isAutomatic': photo.isAutomatic,
      if (finding != null && suggestion != null)
        'finding': {
          'type': suggestion.type.name,
          'severity': suggestion.severity,
          'confidence': suggestion.confidence,
          'he': suggestion.descriptionHe,
          'ar': suggestion.descriptionAr,
          'en': suggestion.descriptionEn,
          'chosenPoint': _encodePoint(finding.chosenPoint),
          'chosenType': finding.chosenType?.name,
          'chosenSeverity': finding.chosenSeverity,
        },
    }),
  );
  final bytes = Uint8List(_headerLength + text.length + photo.jpeg.length)
    ..setAll(_headerLength, text)
    ..setAll(_headerLength + text.length, photo.jpeg);
  final header = ByteData.sublistView(bytes)
    ..setUint8(4, _version)
    ..setUint32(5, text.length);
  header.setUint32(0, checksumOf(bytes));
  return bytes;
}

/// Throws a [FormatException] when the file cannot be used.
@visibleForTesting
KeptPhoto decodeKeptPhoto(Uint8List bytes) {
  if (bytes.length < _headerLength) throw const FormatException('too short');
  final header = ByteData.sublistView(bytes);
  if (header.getUint32(0) != checksumOf(bytes)) {
    throw const FormatException('wrong checksum');
  }
  if (header.getUint8(4) != _version) throw const FormatException('version');
  try {
    final photoStart = _headerLength + header.getUint32(5);
    final text = jsonDecode(
      utf8.decode(Uint8List.sublistView(bytes, _headerLength, photoStart)),
    ) as Map<String, dynamic>;
    final ids = ReportIds(
      reportId: text['reportId'] as String,
      issueId: text['issueId'] as String,
      photoId: text['photoId'] as String,
    );
    final photo = DrivePhoto(
      jpeg: Uint8List.sublistView(bytes, photoStart),
      takenAt: DateTime.fromMillisecondsSinceEpoch(text['takenAt'] as int),
      point: _decodePoint(text['point']),
      accuracyMeters: (text['accuracy'] as num?)?.toDouble(),
      isAutomatic: text['isAutomatic'] as bool,
    )..ids = ids;
    final finding = text['finding'] as Map<String, dynamic>?;
    if (finding == null) return (photo: photo, finding: null);
    final chosenType = finding['chosenType'] as String?;
    return (
      photo: photo,
      finding: DriveFinding(
        ids: ids,
        photo: photo,
        suggestion: ClassificationSuggestion(
          type: IssueType.values.byName(finding['type'] as String),
          severity: finding['severity'] as int,
          confidence: (finding['confidence'] as num).toDouble(),
          descriptionHe: finding['he'] as String,
          descriptionAr: finding['ar'] as String,
          descriptionEn: finding['en'] as String?,
        ),
        chosenPoint: _decodePoint(finding['chosenPoint']),
        chosenType: chosenType == null
            ? null
            : IssueType.values.byName(chosenType),
        chosenSeverity: finding['chosenSeverity'] as int?,
      ),
    );
  } catch (e) {
    throw FormatException('$e');
  }
}

List<double>? _encodePoint(LatLng? point) =>
    point == null ? null : [point.latitude, point.longitude];

LatLng? _decodePoint(Object? value) => switch (value) {
  [final num lat, final num lng] => LatLng(lat.toDouble(), lng.toDouble()),
  _ => null,
};
