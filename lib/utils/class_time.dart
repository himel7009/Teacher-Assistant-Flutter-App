import 'package:flutter/material.dart';

/// Short day names, in the order DateTime.weekday counts them (Monday is 1).
const List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// The text a time is stored as, e.g. "09:05 AM".
String formatTime(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '${hour.toString().padLeft(2, '0')}:$minute $period';
}

/// Reads a stored time back, or returns null if it is not one.
TimeOfDay? parseTime(String text) {
  final match = RegExp(
    r'^(\d{1,2}):(\d{2}) (AM|PM)$',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (match == null) return null;
  final hour = int.parse(match[1]!) % 12;
  final isPm = match[3]!.toUpperCase() == 'PM';
  return TimeOfDay(hour: isPm ? hour + 12 : hour, minute: int.parse(match[2]!));
}

int minutesOfDay(TimeOfDay time) => time.hour * 60 + time.minute;

/// What is wrong with a start and end time, or null if they are fine.
String? timeRangeError(TimeOfDay? start, TimeOfDay? end) {
  if (start == null || end == null) return 'Choose a start and an end time.';
  if (minutesOfDay(end) <= minutesOfDay(start)) {
    return 'The end time must be after the start time.';
  }
  return null;
}
