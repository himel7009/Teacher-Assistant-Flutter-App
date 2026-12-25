import '../models/attendance_model.dart';
import 'live_collection.dart';

class AttendanceProvider extends LiveCollection<AttendanceRecord> {
  AttendanceProvider() : super('attendance');

  List<AttendanceRecord> get records => items;

  @override
  AttendanceRecord fromMap(Map<String, dynamic> data, String id) =>
      AttendanceRecord.fromMap(data, id);

  /// Saves a day's attendance, replacing what was saved for it before.
  Future<void> saveAttendance(AttendanceRecord record) async {
    final saved = await collection
        .where('date', isEqualTo: record.date)
        .where('courseId', isEqualTo: record.courseId)
        .get();

    if (saved.docs.isNotEmpty) {
      await saved.docs.first.reference.update(record.toMap());
    } else {
      await collection.add(record.toMap());
    }
  }

  AttendanceRecord? getRecord(String date, String courseId) => records
      .where((r) => r.date == date && r.courseId == courseId)
      .firstOrNull;
}
