// SF-26 without screens: the materials of the route, the shift, its copy on
// the phone, and the controller (FR-44, US-20).

import 'package:citylens_ai/features/delete_account/phone_cleanup.dart';
import 'package:citylens_ai/features/shift_start/crew_shift.dart';
import 'package:citylens_ai/features/shift_start/materials.dart';
import 'package:citylens_ai/features/shift_start/shift_controller.dart';
import 'package:citylens_ai/features/shift_start/shift_store.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _start = DateTime(2027, 1, 4, 7);

MaterialNeed _need(int quantity, [CrewMaterial? material]) => MaterialNeed(
  material: material ?? CrewMaterial.coldAsphalt,
  quantity: quantity,
  type: IssueType.pothole,
  tasks: 1,
);

/// Lets the reads and writes of the store finish.
Future<void> _settle() => Future.delayed(const Duration(milliseconds: 5));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('materials', () {
    test('3 potholes and 3 lights: the sum for each material (US-20)', () {
      final needs = materialsFor([
        for (var i = 0; i < 3; i++) ...[
          IssueType.pothole,
          IssueType.brokenLight,
        ],
      ]);
      expect(
        {for (final n in needs) n.material: n.quantity},
        {
          for (final type in [IssueType.pothole, IssueType.brokenLight])
            for (final MapEntry(:key, :value)
                in materialsPerTask[type]!.entries)
              key: value * 3,
        },
      );
      expect(needs.every((n) => n.tasks == 3), isTrue);
    });

    test('"other" adds nothing and is counted for the note', () {
      final tasks = [IssueType.other, IssueType.waste, IssueType.other];
      expect(materialsFor(tasks).every((n) => n.type == IssueType.waste), true);
      expect(tasksWithoutMaterials(tasks), 2);
      expect(materialsFor([IssueType.other]), isEmpty);
      expect(materialsFor([]), isEmpty);
    });

    test('the table is complete: every type, every material once', () {
      expect(materialsPerTask.keys, unorderedEquals(IssueType.values));
      expect([
        for (final table in materialsPerTask.values) ...table.keys,
      ], unorderedEquals(CrewMaterial.values));
      expect([
        for (final table in materialsPerTask.values) ...table.values,
      ], everyElement(greaterThan(0)));
      expect({
        for (final m in CrewMaterial.values) m.code,
      }, hasLength(CrewMaterial.values.length));
    });
  });

  group('the shift', () {
    final shift = CrewShift(startedAt: _start);

    test('ends after 16 hours; a start in the future is no shift', () {
      expect(shift.isActiveAt(_start), isTrue);
      expect(
        shift.isActiveAt(
          _start.add(maxShift - const Duration(milliseconds: 1)),
        ),
        isTrue,
      );
      expect(shift.isActiveAt(_start.add(maxShift)), isFalse);
      expect(
        shift.isActiveAt(_start.subtract(const Duration(seconds: 1))),
        isFalse,
      );
    });

    test('16 real hours also over the change to summer time', () {
      final evening = CrewShift(startedAt: DateTime(2027, 3, 27, 20));
      final end = evening.startedAt.add(maxShift);
      expect(
        evening.isActiveAt(end.subtract(const Duration(minutes: 1))),
        true,
      );
      expect(evening.isActiveAt(end), isFalse);
    });

    test('a mark holds only while the quantity is enough', () {
      final marked = shift.withTaken(_need(4), isTaken: true);
      expect(marked.hasTaken(_need(4)), isTrue);
      expect(marked.hasTaken(_need(2)), isTrue);
      expect(marked.hasTaken(_need(6)), isFalse);
      expect(
        marked.withTaken(_need(4), isTaken: false).hasTaken(_need(1)),
        isFalse,
      );
    });

    test('saved and read again', () {
      final copy = CrewShift.decode(
        shift.withTaken(_need(4), isTaken: true).encode(),
      )!;
      expect(copy.startedAt, _start);
      expect(copy.taken, {CrewMaterial.coldAsphalt: 4});
    });

    for (final damaged in [
      '',
      'x',
      '[]',
      '{}',
      'null',
      '{"startedAt":"7","taken":{}}',
      '{"startedAt":1,"taken":[]}',
      '{"startedAt":9223372036854775807,"taken":{}}',
    ]) {
      test('damaged value "$damaged": no shift', () {
        expect(CrewShift.decode(damaged), isNull);
      });
    }

    test('unknown materials and quantities are left out', () {
      final copy = CrewShift.decode(
        '{"startedAt":1,"taken":{"gold":3,"cold_asphalt":"x","lamp_fuse":2}}',
      )!;
      expect(copy.taken, {CrewMaterial.lampFuse: 2});
    });
  });

  group('the copy on the phone', () {
    const store = ShiftStore();

    test('each worker has an own shift', () async {
      await store.save('a', CrewShift(startedAt: _start));
      expect(await store.load('b', _start), isNull);
      expect((await store.load('a', _start))!.startedAt, _start);
    });

    test('old, future and damaged shifts of anybody are deleted', () async {
      SharedPreferences.setMockInitialValues({
        'crew_shift_old': CrewShift(startedAt: _start.subtract(maxShift))
            .encode(),
        'crew_shift_future': CrewShift(
          startedAt: _start.add(const Duration(days: 1)),
        ).encode(),
        'crew_shift_damaged': '{',
        'crew_shift_number': 7,
        'crew_shift_ok': CrewShift(startedAt: _start).encode(),
        'language': 'ar',
      });
      for (final uid in ['old', 'future', 'damaged', 'number']) {
        expect(await store.load(uid, _start), isNull, reason: uid);
      }
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'crew_shift_ok', 'language'});
    });

    test('deleting an account deletes its shift only (SF-25)', () async {
      await store.save('a', CrewShift(startedAt: _start));
      await store.save('b', CrewShift(startedAt: _start));
      await const PhoneCleanup().deleteFiles('a');
      expect(await store.load('a', _start), isNull);
      expect(await store.load('b', _start), isNotNull);
    });
  });

  group('ShiftController', () {
    late DateTime now;
    late ShiftController shifts;
    setUp(() {
      now = _start;
      shifts = ShiftController(clock: () => now);
    });
    tearDown(() => shifts.dispose());

    test('start, marks, a restart of the app, end', () async {
      shifts.onUserChanged('a');
      expect(shifts.isLoading, isTrue);
      shifts.start(); // too early: nothing is known yet
      expect(shifts.active, isNull);
      await _settle();
      expect(shifts.isLoading, isFalse);
      shifts.setTaken(_need(2), isTaken: true); // before the start
      expect(shifts.active, isNull);
      shifts.start();
      expect(shifts.hasTaken(_need(2)), isTrue);
      now = now.add(const Duration(hours: 1));
      shifts.start(); // never a second shift
      expect(shifts.active!.startedAt, _start);
      await _settle();

      final restarted = ShiftController(clock: () => now)..onUserChanged('a');
      addTearDown(restarted.dispose);
      await _settle();
      expect(restarted.active!.startedAt, _start);
      expect(restarted.hasTaken(_need(2)), isTrue);
      restarted.end();
      expect(restarted.active, isNull);
      expect(restarted.hasTaken(_need(2)), isFalse);
      await _settle();
      expect(await const ShiftStore().load('a', now), isNull);
    });

    test('two workers, one after the other', () async {
      shifts.onUserChanged('a');
      await _settle();
      shifts.start();
      shifts.onUserChanged(null);
      expect(shifts.active, isNull);
      shifts.onUserChanged('b');
      await _settle();
      expect(shifts.active, isNull);
      shifts.onUserChanged('a');
      await _settle();
      expect(shifts.active!.startedAt, _start);
    });

    test('a user who left while loading changes nothing', () async {
      await const ShiftStore().save('a', CrewShift(startedAt: _start));
      shifts.onUserChanged('a');
      shifts.onUserChanged('b');
      await _settle();
      expect(shifts.isLoading, isFalse);
      expect(shifts.active, isNull);
    });

    test('an old shift ends when the app opens again', () async {
      shifts.onUserChanged('a');
      await _settle();
      shifts.start();
      await _settle();
      now = now.add(maxShift);
      var told = 0;
      shifts.addListener(() => told++);
      shifts.check();
      expect(told, 1);
      await _settle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('marks without a shift are forgotten after 16 hours', () async {
      shifts.onUserChanged('a');
      await _settle();
      shifts.setTaken(_need(2), isTaken: true);
      now = now.add(maxShift);
      expect(shifts.hasTaken(_need(2)), isFalse);
    });

    testWidgets('an open app ends the shift by itself', (tester) async {
      // Made here, so that its timer runs on the clock of the test.
      final shifts = ShiftController(clock: () => now);
      shifts.onUserChanged('a');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 5));
      shifts.start();
      expect(shifts.active, isNotNull);
      var told = 0;
      shifts.addListener(() => told++);
      now = now.add(maxShift - const Duration(seconds: 1));
      await tester.pump(maxShift - const Duration(seconds: 1));
      expect(shifts.active, isNotNull);
      expect(told, 0);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(shifts.active, isNull);
      expect(told, 1);
      shifts.dispose();
    });
  });
}
