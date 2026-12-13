import '../../domain/enums.dart';

/// Every route path of the app in one place.
abstract final class Routes {
  // Supporting flow
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const lock = '/lock';

  // Bottom-nav branches (order = AppBottomNav order)
  static const home = '/home';
  static const timetable = '/timetable';
  static const courses = '/courses';
  static const calendar = '/calendar';
  static const profile = '/profile';

  // Secondary screens
  static const notifications = '/notifications';
  static const semesters = '/semesters';
  static const data = '/data';
  static const profileEdit = '/edit/profile';
  static const semesterNew = '/new/semester';
  static const courseNew = '/new/course';

  static String search({SearchItemType? type}) =>
      type == null ? '/search' : '/search?type=${type.name}';

  static String course(int id, {int tab = 0}) => '/course/$id?tab=$tab';
  static String courseEdit(int id) => '/edit/course/$id';

  static String semester(int id) => '/semester/$id';
  static String semesterEdit(int id) => '/edit/semester/$id';

  static String sessionNew({int? courseId, int? day}) =>
      _withQuery('/new/session', {'courseId': courseId, 'day': day});
  static String sessionEdit(int id) => '/edit/session/$id';

  static String assignment(int id) => '/assignment/$id';
  static String assignmentNew({int? courseId}) =>
      _withQuery('/new/assignment', {'courseId': courseId});
  static String assignmentEdit(int id) => '/edit/assignment/$id';

  static String project(int id) => '/project/$id';
  static String projectOfPhase(int phaseId) => '/phase/$phaseId';
  static String projectNew({int? courseId}) => _withQuery('/new/project', {'courseId': courseId});
  static String projectEdit(int id) => '/edit/project/$id';
  static String phaseNew(int projectId) => '/new/phase?projectId=$projectId';
  static String phaseEdit(int id) => '/edit/phase/$id';

  static String exam(int id) => '/exam/$id';
  static String examNew({int? courseId}) => _withQuery('/new/exam', {'courseId': courseId});
  static String examEdit(int id) => '/edit/exam/$id';

  static String event(int id) => '/event/$id';
  static String eventNew({DateTime? date}) =>
      _withQuery('/new/event', {'date': date?.millisecondsSinceEpoch});
  static String eventEdit(int id) => '/edit/event/$id';

  /// Where a reminder/notification payload ("type:id") should navigate.
  static String? forPayload(String payload) {
    final parts = payload.split(':');
    if (parts.length != 2) return null;
    final id = int.tryParse(parts[1]);
    final type = TargetType.tryParse(parts[0]);
    if (id == null || type == null) return null;
    return forTarget(type, id);
  }

  static String forTarget(TargetType type, int id) {
    switch (type) {
      case TargetType.assignment:
        return assignment(id);
      case TargetType.phase:
        return projectOfPhase(id);
      case TargetType.exam:
        return exam(id);
      case TargetType.event:
        return event(id);
      case TargetType.course:
        return course(id);
    }
  }

  static String _withQuery(String path, Map<String, Object?> params) {
    final q = params.entries
        .where((e) => e.value != null)
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    return q.isEmpty ? path : '$path?$q';
  }
}
