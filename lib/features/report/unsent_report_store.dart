import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../models/issue.dart';
import 'report_repository.dart';

/// A finished report that is kept on this phone until it is safe.
typedef UnsentReport = ({NewReport report, DateTime savedAt});

const _channel = MethodChannel('com.citylensai.app/private_storage');

/// A folder that is never in a backup. Android only for now: on iOS nobody
/// answers and this throws (M6).
Future<Directory> noBackupFolder() async =>
    Directory((await _channel.invokeMethod<String>('noBackupFolder'))!);

/// Keeps finished reports in files, so that closing the app while it shows
/// "Sending…" loses nothing (SF-9, NFR-12).
///
/// One file per report, in one folder per account, so one account never reads
/// the reports of another. A file has only the blurred photo (FR-23).
class UnsentReportStore {
  const UnsentReportStore({this.privateFolder = noBackupFolder});

  /// A folder that only this app can read and that is never backed up.
  final Future<Directory> Function() privateFolder;

  /// The uid becomes a folder name, so it must not contain "/" or "..".
  Future<Directory> _folderOf(String userId) async {
    final name = base64Url.encode(utf8.encode(userId));
    return Directory('${(await privateFolder()).path}/unsent_reports/$name');
  }

  File _file(Directory folder, String reportId) =>
      File('${folder.path}/$reportId.report');

  /// Saves [report], over an older version of the same draft. When this
  /// returns, the whole file is on the disk. Throws when that is not
  /// possible, for example when the phone is full.
  Future<void> save(NewReport report, DateTime now) async {
    final folder = await _folderOf(report.userId);
    await folder.create(recursive: true);
    final file = _file(folder, report.ids.reportId);
    // First another name, then a rename: a kill or a full disk in the middle
    // never leaves half a report under the real name.
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(encodeUnsentReport(report, now), flush: true);
      await part.rename(file.path);
    } catch (_) {
      await _delete(part);
      rethrow;
    }
  }

  /// The reports of [userId] that wait on this phone, oldest first.
  Future<List<UnsentReport>> load(String userId) async {
    final folder = await _folderOf(userId);
    if (!await folder.exists()) return const [];
    final found = <UnsentReport>[];
    await for (final file in folder.list()) {
      if (file is! File) continue;
      if (file.path.endsWith('.part')) {
        await _deleteIfOld(file);
        continue;
      }
      try {
        final unsent = decodeUnsentReport(await file.readAsBytes());
        if (unsent == null) continue; // from a newer app version: leave it
        if (unsent.report.userId != userId) throw const FormatException('uid');
        found.add(unsent);
      } on FormatException catch (e) {
        // Damaged: nobody can ever read it again, and it must not stop the
        // other reports.
        debugPrint('Deleted a damaged unsent report: $e');
        await _delete(file);
      } on FileSystemException catch (e) {
        debugPrint('Could not read an unsent report: $e');
      }
    }
    return found..sort((a, b) => a.savedAt.compareTo(b.savedAt));
  }

  /// The account was deleted (SF-25).
  Future<void> deleteAll(String userId) async {
    final folder = await _folderOf(userId);
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  Future<void> delete(String userId, String reportId) async =>
      _delete(_file(await _folderOf(userId), reportId));

  /// A new ".part" file is a save that is running now. An old one was cut off
  /// in the middle, and nobody will finish it.
  static Future<void> _deleteIfOld(File part) async {
    try {
      final age = DateTime.now().difference(await part.lastModified());
      if (age > const Duration(minutes: 1)) await part.delete();
    } on FileSystemException {
      // Just renamed: that save is done.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (e) {
      debugPrint('Could not delete ${file.uri.pathSegments.last}: $e');
    }
  }
}

// ------------------------------------------------------------ file format
//
// 4 bytes   checksum of everything after it
// 1 byte    version
// 4 bytes   length of the text part
// ...       the text part, JSON
// ...       the photo, JPEG
//
// Version 2 (PRD 1.6, FR-73): the text part also has "extraPhotos", the id and
// the size of every other photo, and those photos follow the main one. A
// report with one photo is still written as version 1, so that the app of
// version 0.2 can read it too.
//
// Later versions of the app must be able to read versions 1 and 2: a report
// can wait here during an app update.

const int _version = 2;
const int _headerLength = 9;

@visibleForTesting
Uint8List encodeUnsentReport(
  NewReport report,
  DateTime savedAt, {
  int? version,
}) {
  final extras = report.extraJpegs;
  final text = utf8.encode(
    jsonEncode({
      'savedAt': savedAt.millisecondsSinceEpoch,
      'reportId': report.ids.reportId,
      'issueId': report.ids.issueId,
      'photoId': report.ids.photoId,
      'userId': report.userId,
      'type': report.type.name,
      'severity': report.severity,
      'lat': report.lat,
      'lng': report.lng,
      'description': report.description,
      'descriptionHe': report.descriptionHe,
      'descriptionAr': report.descriptionAr,
      'descriptionEn': report.descriptionEn,
      'classificationPending': report.classificationPending,
      if (extras.isNotEmpty)
        'extraPhotos': [
          for (final (i, id) in report.ids.extraPhotoIds.indexed)
            {'id': id, 'size': extras[i].length},
        ],
    }),
  );
  final photos = [report.jpeg, ...extras];
  final bytes = Uint8List(
    photos.fold(_headerLength + text.length, (sum, p) => sum + p.length),
  );
  final header = ByteData.sublistView(bytes)
    ..setUint8(4, version ?? (extras.isEmpty ? 1 : _version))
    ..setUint32(5, text.length);
  bytes.setAll(_headerLength, text);
  var end = _headerLength + text.length;
  for (final photo in photos) {
    bytes.setAll(end, photo);
    end += photo.length;
  }
  header.setUint32(0, checksumOf(bytes));
  return bytes;
}

/// Null when a newer version of the app wrote the file. Throws a
/// [FormatException] when the file is damaged.
@visibleForTesting
UnsentReport? decodeUnsentReport(Uint8List bytes) {
  if (bytes.length < _headerLength) throw const FormatException('too short');
  final header = ByteData.sublistView(bytes);
  if (header.getUint32(0) != checksumOf(bytes)) {
    throw const FormatException('wrong checksum');
  }
  if (header.getUint8(4) > _version) return null;
  final photoStart = _headerLength + header.getUint32(5);
  try {
    final text = jsonDecode(
      utf8.decode(Uint8List.sublistView(bytes, _headerLength, photoStart)),
    ) as Map<String, dynamic>;
    final extras = [
      for (final extra in text['extraPhotos'] as List? ?? const [])
        (id: extra['id'] as String, size: extra['size'] as int),
    ];
    // The other photos are at the end of the file, in their order.
    var next = extras.fold(bytes.length, (end, extra) => end - extra.size);
    final jpeg = Uint8List.sublistView(bytes, photoStart, next);
    return (
      savedAt: DateTime.fromMillisecondsSinceEpoch(text['savedAt'] as int),
      report: NewReport(
        ids: ReportIds(
          reportId: text['reportId'] as String,
          issueId: text['issueId'] as String,
          photoId: text['photoId'] as String,
          extraPhotoIds: [for (final extra in extras) extra.id],
        ),
        userId: text['userId'] as String,
        type: IssueType.values.byName(text['type'] as String),
        severity: text['severity'] as int,
        lat: (text['lat'] as num).toDouble(),
        lng: (text['lng'] as num).toDouble(),
        description: text['description'] as String,
        descriptionHe: text['descriptionHe'] as String,
        descriptionAr: text['descriptionAr'] as String,
        descriptionEn: text['descriptionEn'] as String?,
        classificationPending: text['classificationPending'] as bool,
        jpeg: jpeg,
        extraJpegs: [
          for (final extra in extras)
            Uint8List.sublistView(bytes, next, next += extra.size),
        ],
      ),
    );
  } catch (e) {
    throw FormatException('$e');
  }
}

/// FNV-1a over everything after the checksum itself. It finds damage; it is
/// not a protection against someone who changes the file on purpose.
int checksumOf(Uint8List bytes) {
  var hash = 0x811c9dc5;
  for (var i = 4; i < bytes.length; i++) {
    hash = ((hash ^ bytes[i]) * 0x01000193) & 0xffffffff;
  }
  return hash;
}
