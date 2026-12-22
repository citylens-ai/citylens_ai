import 'package:citylens_ai/features/report/lenient_app_check.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// A FirebaseAppCheck that returns [token], or throws [error] when set.
/// Only the token methods are used here; any other call fails the test.
class _FakeAppCheck implements FirebaseAppCheck {
  _FakeAppCheck({this.token, this.error});

  final String? token;
  final Object? error;
  int calls = 0;

  @override
  Future<String?> getToken([bool? forceRefresh]) async {
    calls++;
    if (error != null) throw error!;
    return token;
  }

  @override
  Future<AppCheckTokenResult?> getTokenResult([bool? forceRefresh]) async {
    calls++;
    if (error != null) throw error!;
    return null;
  }

  @override
  Future<String> getLimitedUseToken() async {
    calls++;
    if (error != null) throw error!;
    return token!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      fail('Unexpected call: ${invocation.memberName}');
}

void main() {
  group('LenientAppCheck', () {
    test('Sprint 01 default: returns null without calling App Check', () async {
      expect(LenientAppCheck.realTokensEnabled, isFalse);
      final inner = _FakeAppCheck(token: 'test-token');
      final appCheck = LenientAppCheck(inner);
      expect(await appCheck.getToken(), isNull);
      expect(await appCheck.getTokenResult(), isNull);
      expect(inner.calls, 0);
    });

    test('returns the token when App Check works', () async {
      final inner = _FakeAppCheck(token: 'test-token');
      expect(
        await LenientAppCheck(inner, useRealTokens: true).getToken(),
        'test-token',
      );
      expect(inner.calls, 1);
    });

    test('returns null instead of throwing when the token request fails '
        '(App attestation failed)', () async {
      final inner = _FakeAppCheck(
        error: FirebaseException(
          plugin: 'firebase_app_check',
          message:
              'Error returned from API. code: 403 '
              'body: App attestation failed.',
        ),
      );
      expect(
        await LenientAppCheck(inner, useRealTokens: true).getToken(),
        isNull,
      );
    });

    test(
      'returns null when App Check is throttled (Too many attempts)',
      () async {
        final inner = _FakeAppCheck(
          error: FirebaseException(
            plugin: 'firebase_app_check',
            message: 'Too many attempts.',
          ),
        );
        expect(
          await LenientAppCheck(inner, useRealTokens: true).getToken(true),
          isNull,
        );
      },
    );

    test('getTokenResult also returns null on errors', () async {
      final inner = _FakeAppCheck(error: Exception('no provider'));
      expect(
        await LenientAppCheck(inner, useRealTokens: true).getTokenResult(),
        isNull,
      );
    });

    // getLimitedUseToken() cannot return null (its type is Future<String>),
    // so it stays a plain forward. That is safe only while firebase_ai never
    // calls it, i.e. while we do not ask for limited-use tokens.
    test('the Gemini calls do not ask for limited-use tokens', () {
      expect(LenientAppCheck.limitedUseTokens, isFalse);
    });

    test('getLimitedUseToken forwards, and is NOT lenient', () async {
      final ok = _FakeAppCheck(token: 'limited-token');
      expect(await LenientAppCheck(ok).getLimitedUseToken(), 'limited-token');
      expect(ok.calls, 1);

      final failing = _FakeAppCheck(error: Exception('no provider'));
      await expectLater(
        LenientAppCheck(failing).getLimitedUseToken(),
        throwsException,
      );
    });
  });
}
