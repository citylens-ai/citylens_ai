// The accounts of workers (SF-20, SF-21) without screens: codes, creating an
// account in the middle of errors, and signing in with a code. The rules are
// checked by tool/emulator/check_staff_rules.dart.

import 'dart:math';

import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/firebase_auth_repository.dart';
import 'package:citylens_ai/features/staff/firebase_staff_repository.dart';
import 'package:citylens_ai/features/staff/staff_code.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_server.dart';

/// Firestore that refuses transactions while [error] is set.
class _Firestore extends FakeFirebaseFirestore {
  FirebaseException? error;

  /// The write arrives, and only the answer is lost.
  bool loseAnswer = false;

  /// Reading a document of this collection fails with this code.
  final Map<String, String> readErrors = {};

  /// Called once, after the next write arrived.
  void Function()? afterWrite;

  @override
  Future<void> maybeThrowSecurityException(String path, Object method) async {
    if (readErrors[path.split('/').first] case final code?) {
      throw _firestoreError(code);
    }
  }

  /// The security rules of v0.2-week1: a manager cannot read the document of
  /// somebody else, and nobody can read a code.
  void useOldRules() => readErrors.addAll({
    'users': 'permission-denied',
    'staffCodes': 'permission-denied',
  });

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    if (error case final error? when !loseAnswer) throw error;
    final result = await super.runTransaction(handler);
    afterWrite?.call();
    afterWrite = null;
    if (error case final error?) throw error;
    return result;
  }
}

FirebaseException _firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  group('codes and passwords', () {
    test('a code: 8 letters without look-alikes', () {
      for (var i = 0; i < 500; i++) {
        final code = newStaffCode();
        expect(code, matches(RegExp(r'^[A-HJKMNP-Z2-9]{8}$')));
        expect(normalizeStaffCode(code), code);
        expect(normalizeStaffCode(formatStaffCode(code)), code);
      }
    });

    test('a password: 12 letters, both cases and a digit', () {
      for (var i = 0; i < 500; i++) {
        final password = newFirstPassword();
        expect(password, hasLength(12));
        expect(password, isNot(matches(RegExp('[01OIlo]'))));
        expect(password, matches(RegExp('[A-Z]')));
        expect(password, matches(RegExp('[a-z]')));
        expect(password, matches(RegExp('[0-9]')));
      }
      // Two with the same start are the same: nothing is hidden in between.
      expect(newFirstPassword(Random(1)), newFirstPassword(Random(1)));
    });

    test('what people type', () {
      expect(normalizeStaffCode(' abcd-2345 '), 'ABCD2345');
      expect(normalizeStaffCode('abcd 2345'), 'ABCD2345');
      expect(normalizeStaffCode('ABCD–2345'), 'ABCD2345');
      for (final wrong in [
        '',
        'ABCD234',
        'ABCD23456',
        'ABCD0345',
        'a@b.com',
        'אבגד2345',
      ]) {
        expect(normalizeStaffCode(wrong), isNull, reason: wrong);
      }
    });

    test('hidden addresses', () {
      for (final domain in hiddenEmailDomains) {
        final email = newHiddenEmail(domain);
        expect(isHiddenEmail(email), isTrue);
        expect(newHiddenEmail(domain), isNot(email));
      }
      expect(isHiddenEmail('someone@example.com'), isFalse);
      expect(isHiddenEmail('staff.citylens.invalid@gmail.com'), isFalse);
    });
  });

  late FakeAuthServer server;
  late _Firestore db;
  setUp(() {
    server = FakeAuthServer();
    db = _Firestore();
  });

  /// What is really there, also when the app may not read it.
  Future<Map<String, dynamic>?> doc(String path) async {
    final errors = {...db.readErrors};
    db.readErrors.clear();
    final data = (await db.doc(path).get()).data();
    db.readErrors.addAll(errors);
    return data;
  }

  group('adding a worker', () {
    late FakeServerAuth second;
    late FirebaseStaffRepository staff;
    setUp(() {
      second = FakeServerAuth(server);
      staff = FirebaseStaffRepository(
        firestore: db,
        managerId: () => 'boss',
        openSecondAuth: () async => second,
      );
    });

    Future<StaffFailure?> add(NewWorker worker) async {
      try {
        await staff.add(worker);
        return null;
      } on StaffException catch (e) {
        return e.failure;
      }
    }

    test('writes exactly what the rules allow', () async {
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), isNull);
      final user = await doc('users/${worker.uid}');
      expect(user!.keys, {
        'name',
        'role',
        'createdAt',
        'createdBy',
        'staffCode',
        'active',
        'firstPassword',
      });
      expect(user['role'], 'crew');
      expect(user['createdBy'], 'boss');
      expect(await doc('staffCodes/${worker.code}'), {
        'uid': worker.uid,
        'email': 'dana@mail.com',
      });
      // The password is nowhere in the documents.
      expect(db.dump(), isNot(contains(worker.password)));
      expect(server.accounts['dana@mail.com']!.password, worker.password);
      expect(second.currentUser, isNull);
    });

    test('no email: a hidden address', () async {
      final worker = NewWorker(name: 'Dana');
      expect(await add(worker), isNull);
      expect(isHiddenEmail(server.accounts.keys.single), isTrue);
    });

    test('an email of another account: not touched', () async {
      server.add('taken@mail.com', 'theirs', uid: 'other');
      final worker = NewWorker(name: 'Dana', email: 'taken@mail.com');
      expect(await add(worker), StaffFailure.emailInUse);
      expect(server.accounts['taken@mail.com'], (
        uid: 'other',
        password: 'theirs',
      ));
      expect(await doc('users/other'), isNull);
    });

    test('no connection: nothing was made', () async {
      server.errors['create'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      expect(await add(NewWorker(name: 'Dana')), StaffFailure.network);
      expect(server.accounts, isEmpty);
    });

    test('stopped in the middle: the account is removed, and a second try '
        'works', () async {
      db.error = _firestoreError('unavailable');
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), StaffFailure.notCreated);
      expect(server.accounts, isEmpty);
      db.error = null;
      expect(await add(worker), isNull);
      expect(await doc('users/${worker.uid}'), isNotNull);
    });

    test('refused by the rules: the account is removed', () async {
      db.error = _firestoreError('permission-denied');
      expect(await add(NewWorker(name: 'Dana')), StaffFailure.notCreated);
      expect(server.accounts, isEmpty);
    });

    test('the old rules refuse the write and the reading: not a '
        'success', () async {
      db.useOldRules();
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), StaffFailure.notCreated);
      expect(server.accounts, isEmpty);
      expect(worker.uid, isNull);
      expect(await doc('staffCodes/${worker.code}'), isNull);
      db.readErrors.clear(); // the new rules are published
      expect(await add(worker), isNull);
      expect(await doc('users/${worker.uid}'), isNotNull);
    });

    test('refused, and the account cannot be removed: kept for the next '
        'try, which is not a success either', () async {
      db.useOldRules();
      final offline = FirebaseAuthException(code: 'network-request-failed');
      server.errors['delete'] = offline;
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), StaffFailure.unfinished);
      final uid = worker.uid;
      expect(second.currentUser!.uid, uid);
      expect(await add(worker), StaffFailure.unfinished);
      expect(worker.uid, uid);
      expect(second.currentUser!.uid, uid);
      server.errors.clear();
      expect(await add(worker), StaffFailure.notCreated);
      expect(server.accounts, isEmpty);
    });

    test('the account was removed and only that answer was lost: the next '
        'try makes a new one', () async {
      db.useOldRules();
      server.errors['delete'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), StaffFailure.unfinished);
      final uid = worker.uid;
      server.accounts.clear();
      server.errors.clear();
      db.readErrors.clear();
      expect(await add(worker), isNull);
      expect(worker.uid, isNot(uid));
      expect(server.accounts['dana@mail.com']!.uid, worker.uid);
    });

    for (final collection in ['users', 'staffCodes']) {
      for (final code in ['permission-denied', 'unavailable']) {
        test('saved, but $collection cannot be read back ($code): unfinished, '
            'and nothing is removed', () async {
          db.afterWrite = () => db.readErrors[collection] = code;
          final worker = NewWorker(name: 'Dana');
          expect(await add(worker), StaffFailure.unfinished);
          expect(server.accounts, hasLength(1));
          expect(await doc('users/${worker.uid}'), isNotNull);
          expect(await add(worker), StaffFailure.unfinished);
          expect(server.accounts, hasLength(1));
          db.readErrors.clear();
          expect(await add(worker), isNull);
          expect(server.accounts, hasLength(1));
        });
      }
    }

    test('saved with other values: never shown as finished', () async {
      for (final (path, change) in [
        ('users', {'role': 'resident'}),
        ('users', {'staffCode': 'ZZZZ9999'}),
        ('users', {'active': false}),
        ('staffCodes', {'email': 'other@mail.com'}),
        ('staffCodes', {'uid': 'other'}),
      ]) {
        final worker = NewWorker(name: 'Dana');
        final changing = _ChangedAnswer(path, change);
        staff = FirebaseStaffRepository(
          firestore: changing,
          managerId: () => 'boss',
          openSecondAuth: () async => second,
        );
        expect(
          await add(worker),
          StaffFailure.unfinished,
          reason: '$path $change',
        );
        await second.signOut();
      }
    });

    test('saved, the answer was lost, and Firestore tries again: the same '
        'code', () async {
      final twice = _Twice();
      staff = FirebaseStaffRepository(
        firestore: twice,
        managerId: () => 'boss',
        openSecondAuth: () async => second,
      );
      final worker = NewWorker(name: 'Dana');
      final code = worker.code;
      expect(await add(worker), isNull);
      expect(worker.code, code);
      expect((await twice.doc('users/${worker.uid}').get())['staffCode'], code);
    });

    test('only the answer was lost: it counts as done', () async {
      db
        ..error = _firestoreError('deadline-exceeded')
        ..loseAnswer = true;
      final worker = NewWorker(name: 'Dana');
      expect(await add(worker), isNull);
      expect(server.accounts, hasLength(1));
    });

    test('removing fails too: unfinished, and a second try continues the '
        'same account', () async {
      db.error = _firestoreError('unavailable');
      server.errors['delete'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      final worker = NewWorker(name: 'Dana', email: 'dana@mail.com');
      expect(await add(worker), StaffFailure.unfinished);
      final uid = worker.uid;
      expect(await doc('users/$uid'), isNull, reason: 'no crew access');
      db.error = null;
      expect(await add(worker), isNull);
      expect(worker.uid, uid);
      expect(server.accounts, hasLength(1));
    });

    test('the app was closed in the middle: the next worker cleans '
        'up', () async {
      server.add('half@mail.com', 'x');
      await second.signInWithEmailAndPassword(
        email: 'half@mail.com',
        password: 'x',
      );
      expect(await add(NewWorker(name: 'Dana')), isNull);
      expect(server.accounts.keys, isNot(contains('half@mail.com')));
      expect(server.accounts, hasLength(1));
    });

    test('a finished worker is never removed by the clean-up', () async {
      server.add('done@mail.com', 'x', uid: 'done');
      await db.doc('users/done').set({'role': 'crew'});
      await second.signInWithEmailAndPassword(
        email: 'done@mail.com',
        password: 'x',
      );
      expect(await add(NewWorker(name: 'Dana')), isNull);
      expect(server.accounts.keys, contains('done@mail.com'));
    });

    test('the clean-up never removes an account that it may not '
        'read', () async {
      server.add('unknown@mail.com', 'x');
      await second.signInWithEmailAndPassword(
        email: 'unknown@mail.com',
        password: 'x',
      );
      db.useOldRules();
      expect(await add(NewWorker(name: 'Dana')), StaffFailure.notCreated);
      expect(server.accounts.keys, ['unknown@mail.com']);
    });

    test('no connection during the clean-up: kept for the next try', () async {
      server.add('half@mail.com', 'x');
      await second.signInWithEmailAndPassword(
        email: 'half@mail.com',
        password: 'x',
      );
      db.readErrors['users'] = 'unavailable';
      expect(await add(NewWorker(name: 'Dana')), StaffFailure.network);
      db.readErrors.clear();
      server.errors['delete'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      expect(await add(NewWorker(name: 'Dana')), StaffFailure.network);
      server.errors.clear();
      expect(await add(NewWorker(name: 'Dana')), isNull);
      expect(server.accounts.keys, isNot(contains('half@mail.com')));
    });

    test('Firebase refuses the first hidden domain: the second one', () async {
      final strict = _StrictAuth(server);
      staff = FirebaseStaffRepository(
        firestore: db,
        managerId: () => 'boss',
        openSecondAuth: () async => strict,
      );
      expect(await add(NewWorker(name: 'Dana')), isNull);
      expect(server.accounts.keys.single, endsWith(hiddenEmailDomains[1]));
    });

    test('a code that is taken is replaced', () async {
      final worker = NewWorker(name: 'Dana');
      final taken = worker.code;
      await db.doc('staffCodes/$taken').set({'uid': 'x', 'email': 'x@x.com'});
      expect(await add(worker), isNull);
      expect(worker.code, isNot(taken));
      expect((await doc('staffCodes/$taken'))!['uid'], 'x');
    });

    test('the list: crew only, old accounts too, removed at the end', () async {
      await db.doc('users/r').set({'role': 'resident', 'name': 'R'});
      await db.doc('users/old').set({'role': 'crew', 'email': 'old@mail.com'});
      await db.doc('users/a').set({
        'role': 'crew',
        'name': 'Adam',
        'staffCode': 'ABCD2345',
        'active': false,
      });
      await db.doc('users/b').set({'role': 'crew', 'name': 'Bana'});
      final list = await staff.watchCrew().first;
      expect(
        [for (final m in list) (m.title, m.active)],
        [('Bana', true), ('old@mail.com', true), ('Adam', false)],
      );
      await staff.setActive('old', active: false);
      expect((await doc('users/old'))!['active'], isFalse);
      db.error = _firestoreError('unavailable');
      await expectLater(
        staff.setActive('old', active: true),
        throwsA(isA<StaffException>()),
      );
      expect((await doc('users/old'))!['active'], isFalse);
    });
  });

  group('signing in with a code', () {
    const code = 'ABCD2345';
    late FakeServerAuth auth;
    late FirebaseAuthRepository repository;
    setUp(() async {
      auth = FakeServerAuth(server);
      repository = FirebaseAuthRepository(auth: auth, firestore: db);
      server.add('old@mail.com', 'secret', uid: 'w');
      await db.doc('users/w').set({'role': 'crew', 'staffCode': code});
      await db.doc('staffCodes/$code').set({
        'uid': 'w',
        'email': 'old@mail.com',
      });
    });

    Future<AuthFailure?> run(Future<void> Function() action) async {
      try {
        await action();
        return null;
      } on AuthException catch (e) {
        return e.failure;
      }
    }

    Future<AuthFailure?> signIn({
      String code = code,
      String password = 'secret',
    }) => run(
      () => repository.signInWithCode(
        code: code,
        password: password,
        language: 'he',
      ),
    );

    Future<AuthFailure?> changeEmail({String password = 'secret'}) => run(
      () => repository.changeEmail(
        code: code,
        currentPassword: password,
        newEmail: 'New@mail.com',
        language: 'he',
      ),
    );

    test('right, wrong code, wrong password: both look the same', () async {
      expect(await signIn(), isNull);
      expect(auth.currentUser!.uid, 'w');
      await auth.signOut();
      expect(await signIn(code: 'ZZZZ9999'), AuthFailure.invalidCredentials);
      expect(await signIn(password: 'x'), AuthFailure.invalidCredentials);
      expect(auth.currentUser, isNull);
    });

    test('before, during and after a change of the email', () async {
      await signIn();
      expect(await changeEmail(), isNull);
      expect(auth.emailLinks, ['new@mail.com']);
      expect(await repository.waitingEmail(code: code), 'new@mail.com');
      await auth.signOut();

      expect(await signIn(), isNull, reason: 'the link was not opened yet');
      expect((await doc('staffCodes/$code'))!['newEmail'], 'new@mail.com');
      await auth.signOut();

      server.openEmailLink('old@mail.com', 'new@mail.com');
      expect(await signIn(), isNull, reason: 'the link was opened');
      expect(await doc('staffCodes/$code'), {
        'uid': 'w',
        'email': 'new@mail.com',
        'oldEmail': 'old@mail.com',
      });
      await auth.signOut();
      auth.tried.clear();
      expect(await signIn(), isNull);
      expect(auth.tried, ['new@mail.com']);
      await auth.signOut();

      // Firebase sends the old address a link that undoes the change.
      server.openEmailLink('new@mail.com', 'old@mail.com');
      expect(await signIn(), isNull);
      expect((await doc('staffCodes/$code'))!['email'], 'old@mail.com');
    });

    test(
      'signing in with the new email itself also updates the code',
      () async {
        await signIn();
        await changeEmail();
        await auth.signOut();
        server.openEmailLink('old@mail.com', 'new@mail.com');
        await repository.signIn(
          email: 'new@mail.com',
          password: 'secret',
          language: 'he',
        );
        expect((await doc('staffCodes/$code'))!['email'], 'new@mail.com');
      },
    );

    test('a wrong password or a refused link changes nothing', () async {
      await signIn();
      final before = await doc('staffCodes/$code');
      expect(
        await changeEmail(password: 'x'),
        AuthFailure.wrongCurrentPassword,
      );
      expect(await doc('staffCodes/$code'), before);
      server.errors['verify'] = FirebaseAuthException(
        code: 'email-already-in-use',
      );
      expect(await changeEmail(), AuthFailure.emailAlreadyInUse);
      expect(await doc('staffCodes/$code'), before);
    });

    test('the server did not learn the address: no link is sent', () async {
      await signIn();
      db.error = _firestoreError('unavailable');
      expect(await changeEmail(), AuthFailure.network);
      expect(auth.emailLinks, isEmpty);
    });

    test('an old address that belongs to somebody else now', () async {
      await db.doc('staffCodes/$code').update({
        'email': 'new@mail.com',
        'oldEmail': 'old@mail.com',
      });
      server.accounts['new@mail.com'] = (uid: 'w', password: 'mine');
      server.accounts['old@mail.com'] = (uid: 'other', password: 'secret');
      expect(await signIn(), AuthFailure.invalidCredentials);
      expect(auth.currentUser, isNull);
    });

    test('the rules refuse the codes: an error, never a success', () async {
      await signIn();
      db.useOldRules();
      expect(
        await run(() => repository.sendPasswordResetByCode(code: code)),
        AuthFailure.unknown,
      );
      expect(server.resets, isEmpty);
      await expectLater(
        repository.waitingEmail(code: code),
        throwsA(isA<AuthException>()),
      );
      db.error = _firestoreError('permission-denied');
      expect(await changeEmail(), AuthFailure.unknown);
      expect(auth.emailLinks, isEmpty);
      await auth.signOut();
      expect(await signIn(), AuthFailure.unknown);
      expect(auth.currentUser, isNull);
    });

    test('reset: always the same, and never to a hidden address', () async {
      Future<AuthFailure?> reset(String code) =>
          run(() => repository.sendPasswordResetByCode(code: code));
      expect(await reset(code), isNull);
      expect(server.resets, ['old@mail.com']);
      expect(await reset('ZZZZ9999'), isNull);
      final hidden = newHiddenEmail(hiddenEmailDomains.first);
      server.add(hidden, 'x');
      await db.doc('staffCodes/$code').update({'email': hidden});
      expect(await reset(code), isNull);
      await db.doc('staffCodes/$code').update({
        'email': 'old@mail.com',
        'newEmail': 'new@mail.com',
      });
      expect(await reset(code), isNull);
      expect(server.resets, ['old@mail.com', 'old@mail.com']);
      server.errors['reset'] = FirebaseAuthException(code: 'too-many-requests');
      expect(await reset(code), isNull);
      server.errors['reset'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      expect(await reset(code), AuthFailure.network);
    });

    test('the link was opened, and Firebase kept the sign-in: the code '
        'learns the new address at once', () async {
      await signIn();
      await changeEmail();
      server.openEmailLink('old@mail.com', 'new@mail.com');
      await repository.refreshAccount();
      expect((await doc('staffCodes/$code'))!['email'], 'new@mail.com');
      expect(auth.currentUser, isNotNull);
    });

    test('the link was opened while the app was open: signed out', () async {
      await signIn();
      server.errors['reload'] = FirebaseAuthException(
        code: 'user-token-expired',
      );
      await repository.refreshAccount();
      expect(auth.currentUser, isNull);
    });
  });
}

/// A write that arrives, with [change] in the document of [collection] before
/// anybody reads it.
class _ChangedAnswer extends FakeFirebaseFirestore {
  _ChangedAnswer(this.collectionId, this.change);

  final String collectionId;
  final Map<String, Object> change;

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final result = await super.runTransaction(handler);
    final saved = await collection(collectionId).get();
    await saved.docs.single.reference.update(change);
    return result;
  }
}

/// Loses the answer of every first attempt, like the real library does when it
/// runs the handler again.
class _Twice extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    await super.runTransaction(handler);
    return super.runTransaction(handler);
  }
}

class _StrictAuth extends FakeServerAuth {
  _StrictAuth(super.server);

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) {
    if (email.endsWith('.invalid')) {
      throw FirebaseAuthException(code: 'invalid-email');
    }
    return super.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }
}
