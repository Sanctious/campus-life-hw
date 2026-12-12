/// Storage-backed enums. `storage` is the exact TEXT value kept in SQLite.

enum ExamType {
  midterm('midterm'),
  finalExam('final'),
  quiz('quiz');

  const ExamType(this.storage);
  final String storage;

  static ExamType parse(String value) =>
      ExamType.values.firstWhere((e) => e.storage == value, orElse: () => ExamType.midterm);
}

enum EventCategory {
  academic('academic'),
  workshop('workshop'),
  seminar('seminar'),
  cultural('cultural'),
  sports('sports'),
  personal('personal'),
  other('other');

  const EventCategory(this.storage);
  final String storage;

  static EventCategory parse(String value) =>
      EventCategory.values.firstWhere((e) => e.storage == value, orElse: () => EventCategory.other);
}

/// What a reminder (or an extension) points at.
enum TargetType {
  assignment('assignment'),
  phase('phase'),
  exam('exam'),
  event('event'),
  course('course');

  const TargetType(this.storage);
  final String storage;

  static TargetType? tryParse(String value) {
    for (final t in TargetType.values) {
      if (t.storage == value) return t;
    }
    return null;
  }
}

/// Kinds of items shown in the calendar.
enum CalendarItemType { classSession, assignment, phase, exam, event }

/// Kinds of items found by the global search.
enum SearchItemType { course, assignment, project, exam, event }
