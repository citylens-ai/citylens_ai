import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

// REST access to the LOCAL Firebase emulators, for the scripts in this folder.
//
// There is no option for a host or a project: everything here is fixed to
// this computer and to the demo project, so these scripts cannot be pointed
// at the real project. test/emulator_test.dart checks these values against
// lib/firebase/emulator_config.dart and firebase.json.

const String projectId = 'demo-citylens';
const String host = '127.0.0.1';
const int authPort = 9099;
const int firestorePort = 8080;
const int uiPort = 4000;

const String _authApi =
    'http://$host:$authPort/identitytoolkit.googleapis.com/v1';
const String _database = 'projects/$projectId/databases/(default)';
const String _firestoreApi =
    'http://$host:$firestorePort/v1/$_database/documents';

/// The emulators accept this token as an administrator: it BYPASSES the
/// security rules. It means nothing outside the emulators.
const String adminToken = 'owner';

/// Throws unless the emulators run on this computer with [projectId].
Future<void> requireEmulator() async {
  final Object? config;
  try {
    final response = await http
        .get(Uri.parse('http://$host:$uiPort/api/config'))
        .timeout(const Duration(seconds: 5));
    config = jsonDecode(response.body);
  } on Exception catch (e) {
    throw StateError(
      'The Firebase emulators are not running on $host ($e). '
      'Start them with tool/emulator/start.ps1.',
    );
  }
  checkEmulatorConfig(config);
}

/// The check behind [requireEmulator], on the Emulator UI's answer.
void checkEmulatorConfig(Object? config) {
  final running = config is Map ? config['projectId'] : null;
  if (running != projectId) {
    throw StateError(
      'REFUSED: the emulators run with project "$running", not "$projectId". '
      'Start them with tool/emulator/start.ps1.',
    );
  }
  for (final (name, port) in [
    ('auth', authPort),
    ('firestore', firestorePort),
  ]) {
    final emulator = (config as Map)[name];
    if (emulator is! Map ||
        emulator['host'] != host ||
        emulator['port'] != port) {
      throw StateError('REFUSED: no $name emulator at $host:$port.');
    }
  }
}

/// Deletes every account and document of the demo project.
Future<void> resetEmulator() async {
  await _send(
    'DELETE',
    'http://$host:$authPort/emulator/v1/projects/$projectId/accounts',
    adminToken,
  );
  await _send(
    'DELETE',
    'http://$host:$firestorePort/emulator/v1/$_database/documents',
    adminToken,
  );
}

Future<void> createAccount({
  required String uid,
  required String email,
  required String password,
}) => _send('POST', '$_authApi/projects/$projectId/accounts', adminToken, {
  'localId': uid,
  'email': email,
  'password': password,
});

/// Signs in like the app does and returns the user's ID token.
Future<String> signIn(String email, String password) async {
  final answer = await _send(
    'POST',
    '$_authApi/accounts:signInWithPassword?key=fake-api-key',
    null,
    {'email': email, 'password': password, 'returnSecureToken': true},
  );
  return (answer as Map)['idToken'] as String;
}

/// Creates an account like the app does.
Future<({String uid, String token})> signUp(
  String email,
  String password,
) async {
  final answer = await _send(
    'POST',
    '$_authApi/accounts:signUp?key=fake-api-key',
    null,
    {'email': email, 'password': password, 'returnSecureToken': true},
  ) as Map;
  return (uid: answer['localId'] as String, token: answer['idToken'] as String);
}

/// Asks for the email with a password reset link.
Future<void> askPasswordReset(String email) => _send(
  'POST',
  '$_authApi/accounts:sendOobCode?key=fake-api-key',
  null,
  {'requestType': 'PASSWORD_RESET', 'email': email},
);

/// Asks for the email with a link that changes the address of [token]'s
/// account to [newEmail].
Future<void> askEmailChange(String token, String newEmail) =>
    _send('POST', '$_authApi/accounts:sendOobCode?key=fake-api-key', null, {
      'requestType': 'VERIFY_AND_CHANGE_EMAIL',
      'idToken': token,
      'newEmail': newEmail,
    });

/// The Auth emulator sends no email: it keeps the links. This opens the
/// newest one that was made for [email]. [newPassword] is for a reset link.
Future<void> openNewestLink(String email, {String? newPassword}) async {
  final answer = await _send(
    'GET',
    'http://$host:$authPort/emulator/v1/projects/$projectId/oobCodes',
    adminToken,
  );
  final codes = [
    for (final code in (answer as Map)['oobCodes'] as List)
      if ((code as Map)['email'] == email || code['newEmail'] == email) code,
  ];
  final code = codes.last;
  if (newPassword == null) {
    await _send('POST', '$_authApi/accounts:update?key=fake-api-key', null, {
      'oobCode': code['oobCode'],
    });
  } else {
    await _send(
      'POST',
      '$_authApi/accounts:resetPassword?key=fake-api-key',
      null,
      {'oobCode': code['oobCode'], 'newPassword': newPassword},
    );
  }
}

/// Reads one document; a null [token] is not signed in. Throws an [EmulatorException] when it is refused.
Future<Object?> getDocument(String path, String? token) =>
    _send('GET', '$_firestoreApi/$path', token);

/// Searches every collection called [collection], at any depth.
Future<Object?> queryCollectionGroup(String collection, String? token) =>
    _send('POST', '$_firestoreApi:runQuery', token, {
      'structuredQuery': {
        'from': [
          {'collectionId': collection, 'allDescendants': true},
        ],
      },
    });

/// The documents of [collection] where [field] is [value], [limit] at most.
/// Without [field] it asks for the whole collection.
Future<Object?> queryCollection(
  String collection,
  String? token, {
  String? field,
  String? value,
  int limit = 20,
}) => _send('POST', '$_firestoreApi:runQuery', token, {
  'structuredQuery': {
    'from': [
      {'collectionId': collection},
    ],
    if (field != null)
      'where': {
        'fieldFilter': {
          'field': {'fieldPath': field},
          'op': 'EQUAL',
          'value': {'stringValue': value},
        },
      },
    'limit': limit,
  },
});

/// Writes documents in one atomic batch; a null [token] is not signed in.
Future<void> commit(List<Map<String, Object?>> writes, String? token) =>
    _send('POST', '$_firestoreApi:commit', token, {'writes': writes});

/// A write that creates or replaces a whole document. [serverTimes] are
/// fields the server fills with its own time, as the rules require.
Map<String, Object?> setWrite(
  String path,
  Map<String, Object?> data, {
  List<String> serverTimes = const [],
}) => {
  'update': {'name': '$_database/documents/$path', 'fields': _fields(data)},
  if (serverTimes.isNotEmpty) 'updateTransforms': _serverTimes(serverTimes),
};

/// A write that changes only the given fields of an existing document.
Map<String, Object?> updateWrite(String path, Map<String, Object?> data) => {
  ...setWrite(path, data),
  'updateMask': {'fieldPaths': data.keys.toList()},
  'currentDocument': {'exists': true},
};

/// A write that deletes a document.
Map<String, Object?> deleteWrite(String path) => {
  'delete': '$_database/documents/$path',
};

/// Makes the running Firestore emulator use the rules file at [path].
Future<void> loadRules(String path) => _send(
  'PUT',
  'http://$host:$firestorePort/emulator/v1/projects/$projectId:securityRules',
  adminToken,
  {
    'rules': {
      'files': [
        {'name': path, 'content': File(path).readAsStringSync()},
      ],
    },
  },
);

/// The rules the Firestore emulator evaluates, as it reports them.
Future<String> loadedRules() async {
  final report = await _send(
    'GET',
    'http://$host:$firestorePort/emulator/v1/projects/$projectId:ruleCoverage',
    adminToken,
  );
  final files = ((report as Map)['rules'] as Map)['files'] as List;
  return (files.single as Map)['content'] as String;
}

class EmulatorException implements Exception {
  EmulatorException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  bool get isPermissionDenied =>
      statusCode == 403 && body.contains('PERMISSION_DENIED');

  @override
  String toString() => 'HTTP $statusCode: $body';
}

List<Object?> _serverTimes(List<String> fields) => [
  for (final field in fields)
    {'fieldPath': field, 'setToServerValue': 'REQUEST_TIME'},
];

Future<Object?> _send(
  String method,
  String url,
  String? token, [
  Object? body,
]) async {
  final request = http.Request(method, Uri.parse(url));
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  if (body != null) {
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);
  }
  final response = await http.Response.fromStream(await request.send());
  if (response.statusCode != 200) {
    throw EmulatorException(response.statusCode, response.body);
  }
  return response.body.isEmpty ? null : jsonDecode(response.body);
}

Map<String, Object?> _fields(Map<String, Object?> data) => {
  for (final MapEntry(:key, :value) in data.entries) key: _value(value),
};

/// Firestore's REST format names the type of every value.
Map<String, Object?> _value(Object? value) => switch (value) {
  final bool v => {'booleanValue': v},
  final int v => {'integerValue': '$v'},
  final double v => {'doubleValue': v},
  final String v => {'stringValue': v},
  final DateTime v => {'timestampValue': v.toUtc().toIso8601String()},
  final Uint8List v => {'bytesValue': base64Encode(v)},
  final List<Object?> v => {
    'arrayValue': {
      'values': [for (final item in v) _value(item)],
    },
  },
  _ => throw ArgumentError.value(value, 'value', 'unsupported type'),
};
