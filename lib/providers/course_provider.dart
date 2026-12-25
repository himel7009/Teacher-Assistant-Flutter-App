import '../models/course_model.dart';
import 'live_collection.dart';

class CourseProvider extends LiveCollection<Course> {
  CourseProvider() : super('courses');

  List<Course> get courses => items;

  @override
  Course fromMap(Map<String, dynamic> data, String id) =>
      Course.fromMap(data, id);

  // The list updates itself after each change, because it listens to the cloud

  Future<void> addCourse(Course course) => collection.add(course.toMap());

  Future<void> updateCourse(Course course) =>
      collection.doc(course.id).update(course.toMap());

  Future<void> deleteCourse(String id) => collection.doc(id).delete();
}
