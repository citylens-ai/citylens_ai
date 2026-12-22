import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/close_task/issue_closure.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/features/close_task/task_details_screen.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';

// S-5 task details and closing (SF-5, FR-20, FR-21), in Hebrew.
const _closeTask = 'סגור משימה';
const _takeAfter = 'צלם תמונת "אחרי"';
const _needsPhoto = 'כדי לסגור, צלם קודם תמונת "אחרי"';

/// The mock task S-2 shows first.
final Issue _task = mockRouteIssues.first;

/// Starts the app, signs in as crew and opens the first task of S-2.
/// [takePhoto] stands in for the camera.
Future<FakeIssueRepository> openFirstTask(
  WidgetTester tester, {
  Issue? task,
  Photo? original,
  Uint8List? Function()? takePhoto,
  void Function(Uint8List? original)? onCamera,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  final issues = FakeIssueRepository();
  issues.put(task ?? _task);
  if (original != null) issues.putPhoto(original);

  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      takeAfterPhoto: (context, {original}) async {
        onCamera?.call(original);
        return takePhoto?.call();
      },
      locationService: FakeLocationService(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), 'crew@test.com');
  await tester.enterText(
    find.byType(TextFormField).at(1),
    FakeAuthRepository.testPassword,
  );
  await tester.tap(find.text('כניסה'));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  return issues;
}

/// [issue] with the photo of its first report set to [photoId].
Issue _withPhoto(Issue issue, String photoId) => Issue(
  id: issue.id,
  type: issue.type,
  severity: issue.severity,
  status: issue.status,
  lat: issue.lat,
  lng: issue.lng,
  geohash: issue.geohash,
  priorityScore: issue.priorityScore,
  reportersCount: issue.reportersCount,
  createdAt: issue.createdAt,
  descriptionHe: issue.descriptionHe,
  descriptionAr: issue.descriptionAr,
  photoId: photoId,
);

/// The button by its text (ElevatedButton.icon puts the text inside it).
ButtonStyleButton button(WidgetTester tester, String text) =>
    tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(text),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

Future<void> tapVisible(WidgetTester tester, String text) async {
  // ListView builds only what is on screen, so scroll until the text exists.
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('S-5 shows the task from the repository; closing needs a '
      'photo first (FR-20, FR-21)', (tester) async {
    await openFirstTask(tester);

    expect(find.text('פרטי משימה'), findsOneWidget);
    expect(find.text(_task.descriptionHe), findsOneWidget);
    expect(find.text('אין תמונה מקורית לתקלה הזו'), findsOneWidget);
    expect(button(tester, _closeTask).onPressed, isNull);
    expect(find.text(_needsPhoto), findsOneWidget);
  });

  testWidgets('the original photo is loaded from photos', (tester) async {
    final original = Photo(
      id: 'p-original',
      issueId: _task.id,
      takenBy: 'resident@test.com',
      kind: PhotoKind.report,
      takenAt: DateTime(2026, 12, 1),
      jpeg: Uint8List(10),
    );
    await openFirstTask(
      tester,
      task: _withPhoto(_task, original.id),
      original: original,
    );

    expect(find.text('אין תמונה מקורית לתקלה הזו'), findsNothing);
    final image = tester.widget<Image>(
      find.byWidgetPredicate(
        (w) => w is Image && w.semanticLabel == 'תמונה מקורית',
      ),
    );
    expect((image.image as MemoryImage).bytes, original.jpeg);
  });

  testWidgets('photo, then close: the issue is fixed and the closure saved', (
    tester,
  ) async {
    final issues = await openFirstTask(
      tester,
      takePhoto: () => Uint8List.fromList([1, 2, 3]),
    );

    await tapVisible(tester, _takeAfter);
    expect(find.text(_needsPhoto), findsNothing);
    expect(button(tester, _closeTask).onPressed, isNotNull);

    await tester.tap(find.text(_closeTask));
    await tester.pumpAndSettle();

    final IssueClosure closure = issues.closures[_task.id]!;
    expect(closure.closedBy, 'crew@test.com');
    expect(issues.issues[_task.id]!.status, IssueStatus.fixed);
    expect(
      issues.issues[_task.id]!.verificationResult,
      VerificationResults.notVerified,
    );
    final after = issues.photos.values.single;
    expect(after.kind, PhotoKind.after);
    expect(after.jpeg, [1, 2, 3]);
    // Back on S-2 with a message. S-2 shows real open issues (SF-4), and
    // the only one is now fixed, so the route is empty.
    expect(find.byType(TaskCard), findsNothing);
    expect(find.text('אין משימות פתוחות'), findsOneWidget);
    expect(find.text('המשימה נסגרה'), findsOneWidget);
  });

  testWidgets('without a connection the close waits to be sent (US-7)', (
    tester,
  ) async {
    final issues = await openFirstTask(
      tester,
      takePhoto: () => Uint8List.fromList([1]),
    );
    final server = Completer<void>();
    issues.closeWaitsFor = server.future;

    await tapVisible(tester, _takeAfter);
    await tester.tap(find.text(_closeTask));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(
      find.text('המשימה נסגרה. ממתין לשליחה: היא תישלח כשהחיבור יחזור'),
      findsOneWidget,
    );
    expect(find.byType(TaskCard), findsWidgets);
    server.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a failed close keeps the screen and the photo', (tester) async {
    final issues = await openFirstTask(
      tester,
      takePhoto: () => Uint8List.fromList([1]),
    );
    issues.closeError = StateError('permission-denied');

    await tapVisible(tester, _takeAfter);
    await tester.tap(find.text(_closeTask));
    await tester.pumpAndSettle();

    expect(find.text('לא ניתן לסגור את המשימה. נסה שוב'), findsOneWidget);
    expect(button(tester, _closeTask).onPressed, isNotNull);
    expect(issues.closures, isEmpty);
  });

  testWidgets('the camera gets the original photo for the ghost (FR-45)', (
    tester,
  ) async {
    final original = Photo(
      id: 'p-original',
      issueId: _task.id,
      takenBy: 'resident@test.com',
      kind: PhotoKind.report,
      takenAt: DateTime(2026, 12, 1),
      jpeg: Uint8List.fromList([9, 9, 9]),
    );
    final received = <Uint8List?>[];
    await openFirstTask(
      tester,
      task: _withPhoto(_task, original.id),
      original: original,
      onCamera: received.add,
    );
    await tapVisible(tester, _takeAfter);
    expect(received.single, [9, 9, 9]);
  });

  testWidgets('without an original photo the camera still opens (US-21)', (
    tester,
  ) async {
    final received = <Uint8List?>[];
    await openFirstTask(tester, onCamera: received.add);
    await tapVisible(tester, _takeAfter);
    expect(received, [null]);
  });

  testWidgets('a photo that cannot be processed is not used (FR-23)', (
    tester,
  ) async {
    await openFirstTask(
      tester,
      takePhoto: () => throw const PhotoProcessingException(
        PhotoProcessingFailure.faceDetectionFailed,
      ),
    );
    await tapVisible(tester, _takeAfter);

    expect(find.text('לא ניתן היה לעבד את התמונה. צלם שוב'), findsOneWidget);
    expect(button(tester, _closeTask).onPressed, isNull);
  });

  testWidgets('going back from the camera without a photo changes nothing', (
    tester,
  ) async {
    await openFirstTask(tester, takePhoto: () => null);
    await tapVisible(tester, _takeAfter);
    expect(button(tester, _closeTask).onPressed, isNull);
  });

  testWidgets('an unknown task shows "not found"', (tester) async {
    // S-2 lists only issues that exist (SF-4), so open S-5 directly with an
    // id that is not in the repository (for example a deleted issue).
    await openFirstTask(tester);
    Navigator.pushNamed(
      tester.element(find.byType(TaskDetailsScreen)),
      AppRoutes.taskDetails,
      arguments: 'no-such-issue',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('המשימה לא נמצאה. ייתכן שהיא נמחקה, או שזו משימת דמה.'),
      findsOneWidget,
    );
  });
}
