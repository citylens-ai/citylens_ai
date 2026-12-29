import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/firebase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const failureFor = FirebaseAuthRepository.authFailureFor;

  test('the network code is a connection problem', () {
    expect(failureFor('network-request-failed'), AuthFailure.network);
  });

  test('a connection error hidden in the text is found', () {
    for (final code in ['unknown', 'internal-error']) {
      for (final text in [
        'An internal error has occurred. [ Failed to connect to /10.0.2.2:9099',
        'An internal error has occurred. [ Unable to resolve host "a.b"',
        'An internal error has occurred. [ timeout',
        'Connection timed out',
      ]) {
        expect(failureFor(code, text), AuthFailure.network, reason: text);
      }
    }
  });

  test('other errors do not become a connection problem', () {
    expect(failureFor('unknown'), AuthFailure.unknown);
    expect(failureFor('internal-error', 'Bad state'), AuthFailure.unknown);
    expect(
      failureFor('wrong-password', 'Failed to connect'),
      AuthFailure.invalidCredentials,
    );
  });
}
