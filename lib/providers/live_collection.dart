import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Keeps a list in step with a Firestore collection.
abstract class LiveCollection<T> extends ChangeNotifier {
  final CollectionReference<Map<String, dynamic>> collection;
  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _updates;

  List<T> items = [];

  /// True when the data can't be read, for example when access is refused.
  bool loadFailed = false;

  LiveCollection(String path)
    : collection = FirebaseFirestore.instance.collection(path) {
    _updates = collection.snapshots().listen(
      (snapshot) {
        items = snapshot.docs.map((d) => fromMap(d.data(), d.id)).toList();
        loadFailed = false;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Could not read $path: $error');
        loadFailed = true;
        notifyListeners();
      },
    );
  }

  T fromMap(Map<String, dynamic> data, String id);

  @override
  void dispose() {
    _updates.cancel();
    super.dispose();
  }
}
