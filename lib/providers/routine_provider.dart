import '../models/routine_model.dart';
import 'live_collection.dart';

class RoutineProvider extends LiveCollection<Routine> {
  RoutineProvider() : super('routines');

  List<Routine> get routines => items;

  @override
  Routine fromMap(Map<String, dynamic> data, String id) =>
      Routine.fromMap(data, id);

  Future<void> addRoutine(Routine routine) => collection.add(routine.toMap());

  Future<void> deleteRoutine(String id) => collection.doc(id).delete();
}
