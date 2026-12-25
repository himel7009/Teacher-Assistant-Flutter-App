import '../models/student_model.dart';
import 'live_collection.dart';

class StudentProvider extends LiveCollection<Student> {
  StudentProvider() : super('students');

  List<Student> get students => items;

  @override
  Student fromMap(Map<String, dynamic> data, String id) =>
      Student.fromMap(data, id);

  List<Student> getStudentsByCourse(String courseId) =>
      students.where((s) => s.enrolledCourseIds.contains(courseId)).toList();

  Future<void> addStudent(Student student) => collection.add(student.toMap());

  // Both use the document's own id. Two records can carry the same
  // university ID, and then a lookup by that ID could change the wrong one.

  Future<void> updateStudent(Student student) =>
      collection.doc(student.docId).update(student.toMap());

  Future<void> deleteStudent(Student student) =>
      collection.doc(student.docId).delete();
}
