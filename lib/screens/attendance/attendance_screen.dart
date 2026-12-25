import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/attendance_model.dart';
import '../../models/student_model.dart';
import '../../providers/course_provider.dart';
import '../../providers/student_provider.dart';
import '../../providers/attendance_provider.dart';
import 'attendance_history_screen.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String? _selectedCourseId;
  String _selectedDate =
      "${DateTime.now().month}/${DateTime.now().day}/${DateTime.now().year}";
  Map<String, bool> _tempAttendance = {};
  bool _saving = false;

  void _loadExistingRecord() {
    if (_selectedCourseId == null) return;
    final existingRecord = context.read<AttendanceProvider>().getRecord(
      _selectedDate,
      _selectedCourseId!,
    );
    if (existingRecord != null) {
      setState(() {
        _tempAttendance = Map.from(existingRecord.studentAttendance);
      });
    } else {
      setState(() {
        _tempAttendance.clear();
      });
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0F2851),
              onPrimary: Colors.white,
              onSurface: Color(0xFF0F2851),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = "${picked.month}/${picked.day}/${picked.year}";
      });
      _loadExistingRecord();
    }
  }

  Future<void> _save(String courseId, List<Student> students) async {
    final messenger = ScaffoldMessenger.of(context);
    void tell(String message, Color color) => messenger.showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );

    if (!students.every((s) => _tempAttendance.containsKey(s.id))) {
      tell('Please mark all students before saving.', Colors.redAccent);
      return;
    }

    setState(() => _saving = true);
    try {
      // Marks of students who have since left the course are kept
      await context
          .read<AttendanceProvider>()
          .saveAttendance(
            AttendanceRecord(
              date: _selectedDate,
              courseId: courseId,
              studentAttendance: Map.of(_tempAttendance),
            ),
          )
          .timeout(const Duration(seconds: 8));
      tell('Attendance saved.', Colors.green);
    } on TimeoutException {
      // Firestore keeps the change on the phone and sends it later
      tell(
        'You seem to be offline. Attendance will be sent when you reconnect.',
        Colors.orange,
      );
    } catch (_) {
      tell(
        'Attendance could not be saved. Please try again.',
        Colors.redAccent,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseProvider = context.watch<CourseProvider>();
    final studentProvider = context.watch<StudentProvider>();
    // The chosen course may have been deleted since
    final course = courseProvider.courses
        .where((c) => c.id == _selectedCourseId)
        .firstOrNull;
    final students = course == null
        ? <Student>[]
        : studentProvider.getStudentsByCourse(course.id);
    final markedCount = students
        .where((s) => _tempAttendance.containsKey(s.id))
        .length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        toolbarHeight: 120,
        title: Padding(
          padding: const EdgeInsets.only(top: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mark Attendance',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F2851),
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              if (courseProvider.courses.isNotEmpty)
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    hint: const Text(
                      'Select Course',
                      style: TextStyle(color: Color(0xFF4A5568)),
                    ),
                    value: course?.id,
                    items: courseProvider.courses.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A5A7B),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedCourseId = val;
                      });
                      _loadExistingRecord();
                    },
                  ),
                )
              else
                const Text(
                  'No courses available. Add courses first.',
                  style: TextStyle(fontSize: 14, color: Colors.redAccent),
                ),
            ],
          ),
        ),
      ),
      body: course == null
          ? const Center(
              child: Text(
                'Please select a course above.',
                style: TextStyle(color: Color(0xFF4A5A7B)),
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'RECORD DATE',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                          color: Color(0xFF0F2851),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AttendanceHistoryScreen(
                                courseId: course.id,
                                courseName: course.name,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.history,
                          size: 16,
                          color: Color(0xFF4A5A7B),
                        ),
                        label: const Text(
                          'VIEW HISTORY',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A5A7B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => _pickDate(context),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedDate,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F2851),
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: Color(0xFF4A5A7B),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (students.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 20.0),
                      child: Center(
                        child: Text(
                          'No students enrolled in this course.',
                          style: TextStyle(color: Color(0xFF4A5A7B)),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: students.length,
                        itemBuilder: (context, index) {
                          final student = students[index];
                          final isPresent = _tempAttendance[student.id];

                          return Card(
                            color: Colors.white,
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: const Color(
                                          0xFFD9E2F2,
                                        ),
                                        child: Text(
                                          student.initials,
                                          style: const TextStyle(
                                            color: Color(0xFF0F2851),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              student.name,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF0F2851),
                                              ),
                                            ),
                                            Text(
                                              'ID: ${student.id}',
                                              style: const TextStyle(
                                                color: Color(0xFF4A5A7B),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => setState(
                                            () => _tempAttendance[student.id] =
                                                true,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isPresent == true
                                                  ? const Color(0xFF4A5A7B)
                                                  : const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  const BorderRadius.only(
                                                    topLeft: Radius.circular(4),
                                                    bottomLeft: Radius.circular(
                                                      4,
                                                    ),
                                                  ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              'Present',
                                              style: TextStyle(
                                                color: isPresent == true
                                                    ? Colors.white
                                                    : const Color(0xFF0F2851),
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => setState(
                                            () => _tempAttendance[student.id] =
                                                false,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isPresent == false
                                                  ? const Color(0xFFFA8072)
                                                  : const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  const BorderRadius.only(
                                                    topRight: Radius.circular(
                                                      4,
                                                    ),
                                                    bottomRight:
                                                        Radius.circular(4),
                                                  ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              'Absent',
                                              style: TextStyle(
                                                color: isPresent == false
                                                    ? Colors.white
                                                    : const Color(0xFF0F2851),
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (students.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '$markedCount/${students.length} Students Marked',
                            style: const TextStyle(color: Color(0xFF4A5A7B)),
                          ),
                        ],
                      ),
                    ),
                  if (students.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A5A7B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        onPressed: _saving
                            ? null
                            : () => _save(course.id, students),
                        child: const Text(
                          'Save Attendance',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
