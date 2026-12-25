import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:teacher_assitent/main.dart';
import 'package:teacher_assitent/models/attendance_model.dart';
import 'package:teacher_assitent/models/course_model.dart';
import 'package:teacher_assitent/models/routine_model.dart';
import 'package:teacher_assitent/models/student_model.dart';
import 'package:teacher_assitent/providers/attendance_provider.dart';
import 'package:teacher_assitent/providers/course_provider.dart';
import 'package:teacher_assitent/providers/routine_provider.dart';
import 'package:teacher_assitent/providers/student_provider.dart';
import 'package:teacher_assitent/utils/class_time.dart';

// Stand-ins that keep their data in memory instead of in Firestore

mixin InMemory<T> on ChangeNotifier {
  List<T> items = [];
  bool loadFailed = false;

  void change(void Function() edit) {
    edit();
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCourses extends ChangeNotifier
    with InMemory<Course>
    implements CourseProvider {
  @override
  List<Course> get courses => items;
  @override
  Future<void> addCourse(Course course) async =>
      change(() => items = [...items, course]);
}

class FakeStudents extends ChangeNotifier
    with InMemory<Student>
    implements StudentProvider {
  @override
  List<Student> get students => items;
  @override
  List<Student> getStudentsByCourse(String courseId) =>
      items.where((s) => s.enrolledCourseIds.contains(courseId)).toList();
  @override
  Future<void> addStudent(Student student) async =>
      change(() => items = [...items, student]);
}

class FakeAttendance extends ChangeNotifier
    with InMemory<AttendanceRecord>
    implements AttendanceProvider {
  Future<void> Function() onSave = () async {};
  AttendanceRecord? saved;
  @override
  List<AttendanceRecord> get records => items;
  @override
  AttendanceRecord? getRecord(String date, String courseId) =>
      items.where((r) => r.date == date && r.courseId == courseId).firstOrNull;
  @override
  Future<void> saveAttendance(AttendanceRecord record) async {
    await onSave();
    saved = record;
  }
}

class FakeRoutines extends ChangeNotifier
    with InMemory<Routine>
    implements RoutineProvider {
  @override
  List<Routine> get routines => items;
}

Student student(String name, String id, {String? docId}) => Student(
  docId: docId ?? 'doc-$id',
  id: id,
  name: name,
  email: 'a@b.co',
  enrolledCourseIds: ['c1'],
);

void main() {
  late FakeCourses courses;
  late FakeStudents students;
  late FakeAttendance attendance;
  late FakeRoutines routines;
  final now = DateTime.now();
  final today = '${now.month}/${now.day}/${now.year}';

  setUp(() {
    courses = FakeCourses()
      ..items = [
        Course(
          id: 'c1',
          name: 'Algorithms',
          days: List.of(weekDays),
          startTime: '09:00 AM',
          endTime: '10:30 AM',
          room: '301',
        ),
      ];
    students = FakeStudents()
      ..items = [student('X', '1'), student('Rina Akter', '2')];
    attendance = FakeAttendance();
    routines = FakeRoutines();
  });

  Future<void> open(WidgetTester tester, [String? tab]) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CourseProvider>.value(value: courses),
          ChangeNotifierProvider<StudentProvider>.value(value: students),
          ChangeNotifierProvider<AttendanceProvider>.value(value: attendance),
          ChangeNotifierProvider<RoutineProvider>.value(value: routines),
        ],
        child: const AttendanceApp(),
      ),
    );
    if (tab != null) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
  }

  Future<void> chooseCourse(WidgetTester tester) async {
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Algorithms').last);
    await tester.pumpAndSettle();
  }

  test('times survive being stored and read back', () {
    for (final time in const [
      TimeOfDay(hour: 0, minute: 5),
      TimeOfDay(hour: 12, minute: 0),
      TimeOfDay(hour: 23, minute: 59),
    ]) {
      expect(parseTime(formatTime(time)), time);
    }
    expect(parseTime('Tap to select'), isNull);
    expect(
      timeRangeError(
        const TimeOfDay(hour: 11, minute: 0),
        const TimeOfDay(hour: 10, minute: 0),
      ),
      contains('after the start'),
    );
  });

  test('initials work for any name', () {
    expect(student('X', '1').initials, 'X');
    expect(student('', '1').initials, '?');
    expect(student('Rina Akter', '1').initials, 'RA');
    expect(student('রিনা', '1').initials, isNotEmpty);
  });

  testWidgets('students with one-letter names are listed', (tester) async {
    await open(tester, 'STUDENT');
    expect(find.text('ID: 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('attendance saves after a student has left the course', (
    tester,
  ) async {
    attendance.items = [
      AttendanceRecord(
        date: today,
        courseId: 'c1',
        studentAttendance: {'1': true, '2': true, 'left': false},
      ),
    ];
    await open(tester, 'ATTENDANCE');
    await chooseCourse(tester);
    expect(find.text('2/2 Students Marked'), findsOneWidget);
    await tester.tap(find.text('Absent').first);
    await tester.tap(find.text('Save Attendance'));
    await tester.pump();
    expect(find.text('Attendance saved.'), findsOneWidget);
    expect(attendance.saved!.studentAttendance, {
      '1': false,
      '2': true,
      'left': false,
    });
  });

  testWidgets('attendance needs everyone, and reports a failed save', (
    tester,
  ) async {
    attendance.onSave = () async => throw Exception('refused');
    await open(tester, 'ATTENDANCE');
    await chooseCourse(tester);
    await tester.tap(find.text('Present').first);
    await tester.tap(find.text('Save Attendance'));
    await tester.pumpAndSettle();
    expect(find.textContaining('mark all students'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Present').last);
    await tester.tap(find.text('Save Attendance'));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(find.text('Attendance saved.'), findsNothing);
  });

  testWidgets('saving while offline does not hang', (tester) async {
    attendance.onSave = () => Completer<void>().future;
    await open(tester, 'ATTENDANCE');
    await chooseCourse(tester);
    await tester.tap(find.text('Present').first);
    await tester.tap(find.text('Present').last);
    await tester.tap(find.text('Save Attendance'));
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('deleting the chosen course does not break the screen', (
    tester,
  ) async {
    await open(tester, 'ATTENDANCE');
    await chooseCourse(tester);
    courses.change(() => courses.items = []);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Please select a course above.'), findsOneWidget);
  });

  testWidgets('a student ID cannot be used twice', (tester) async {
    await open(tester, 'STUDENT');
    await tester.tap(find.text('Add Student'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'New Person');
    await tester.enterText(fields.at(1), ' 2 ');
    await tester.enterText(fields.at(2), 'n@b.co');
    await tester.ensureVisible(find.text('Save Record'));
    await tester.tap(find.text('Save Record'));
    await tester.pumpAndSettle();
    expect(find.textContaining('already has this ID'), findsOneWidget);
    await tester.enterText(fields.at(1), '3');
    await tester.tap(find.text('Save Record'));
    await tester.pumpAndSettle();
    expect(students.items.last.id, '3');
  });

  testWidgets('a course can be on Sunday, and problems show in the sheet', (
    tester,
  ) async {
    await open(tester, 'COURSE');
    await tester.tap(find.text('Add Course'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Course'));
    await tester.tap(find.text('Save Course'));
    await tester.pumpAndSettle();
    expect(find.text('Choose at least one day.'), findsOneWidget);
    await tester.ensureVisible(find.text('Sun'));
    await tester.tap(find.text('Sun'));
    await tester.ensureVisible(find.text('Save Course'));
    await tester.tap(find.text('Save Course'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a start and an end time.'), findsOneWidget);
  });

  testWidgets('dashboard shows attendance of those who were marked', (
    tester,
  ) async {
    attendance.items = [
      AttendanceRecord(
        date: '1/5/2026',
        courseId: 'c1',
        studentAttendance: {'1': true, '2': true, 'left': true, 'gone': false},
      ),
    ];
    await open(tester);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('1 course, 2 students'), findsOneWidget);
    expect(find.textContaining('Thorne'), findsNothing);
  });

  testWidgets('refused access is not shown as an empty app', (tester) async {
    courses.loadFailed = true;
    await open(tester);
    expect(find.textContaining('could not be loaded'), findsOneWidget);
  });
}
