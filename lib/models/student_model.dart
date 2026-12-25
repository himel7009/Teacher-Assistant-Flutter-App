import 'package:flutter/widgets.dart' show StringCharacters;

class Student {
  String? docId; // The hidden Firebase ID
  String id; // The visible University ID
  String name;
  String email;
  List<String> enrolledCourseIds;

  Student({
    this.docId,
    required this.id,
    required this.name,
    required this.email,
    required this.enrolledCourseIds,
  });

  /// Up to two letters to show in place of a photo.
  String get initials {
    final words = name.trim().split(RegExp(r'\s+'));
    final letters = words.length > 1
        ? words.first.characters
              .take(1)
              .followedBy(words.last.characters.take(1))
        : words.first.characters.take(2);
    return letters.isEmpty ? '?' : letters.join().toUpperCase();
  }

  factory Student.fromMap(Map<String, dynamic> map, String documentId) {
    return Student(
      docId: documentId,
      id: map['universityId'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      enrolledCourseIds: List<String>.from(map['enrolledCourseIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'universityId': id,
      'name': name,
      'email': email,
      'enrolledCourseIds': enrolledCourseIds,
    };
  }
}
