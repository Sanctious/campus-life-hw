import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../features/activities/assignment_detail_screen.dart';
import '../../features/activities/assignment_form_screen.dart';
import '../../features/activities/exam_detail_screen.dart';
import '../../features/activities/exam_form_screen.dart';
import '../../features/activities/phase_form_screen.dart';
import '../../features/activities/project_detail_screen.dart';
import '../../features/activities/project_form_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/course_details/course_details_screen.dart';
import '../../features/courses/course_form_screen.dart';
import '../../features/courses/courses_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/data_management/data_management_screen.dart';
import '../../features/events/event_detail_screen.dart';
import '../../features/events/event_form_screen.dart';
import '../../features/lock/lock_controller.dart';
import '../../features/lock/lock_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/profile_edit_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/semesters/archived_semester_screen.dart';
import '../../features/semesters/semester_form_screen.dart';
import '../../features/semesters/semesters_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/timetable/session_form_screen.dart';
import '../../features/timetable/timetable_screen.dart';
import 'routes.dart';
import 'shell_scaffold.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Rebuilds redirects when boot/onboarding/lock state changes.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen<bool>(bootedProvider, (_, __) => notifyListeners());
    ref.listen<bool>(lockControllerProvider, (_, __) => notifyListeners());
    ref.listen<bool>(
      settingsProvider.select((s) => s.onboardingDone),
      (_, __) => notifyListeners(),
    );
  }
}

int? _intParam(GoRouterState s, String name) => int.tryParse(s.pathParameters[name] ?? '');

int? _intQuery(GoRouterState s, String name) => int.tryParse(s.uri.queryParameters[name] ?? '');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final booted = ref.read(bootedProvider);
      if (!booted) return loc == Routes.splash ? null : Routes.splash;

      final onboardingDone = ref.read(settingsProvider).onboardingDone;
      if (!onboardingDone) return loc == Routes.onboarding ? null : Routes.onboarding;

      final locked = ref.read(lockControllerProvider);
      if (locked) {
        if (loc == Routes.lock) return null;
        final from = (loc == Routes.splash || loc == Routes.onboarding) ? null : state.uri.toString();
        return from == null ? Routes.lock : '${Routes.lock}?from=${Uri.encodeComponent(from)}';
      }
      if (loc == Routes.lock) {
        final from = state.uri.queryParameters['from'];
        return (from == null || from.isEmpty) ? Routes.home : from;
      }
      if (loc == Routes.splash || loc == Routes.onboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: Routes.lock, builder: (_, __) => const LockScreen()),

      // ---- bottom navigation (5 branches) ---------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShellScaffold(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.home, builder: (_, __) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.timetable, builder: (_, __) => const TimetableScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.courses, builder: (_, __) => const CoursesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.calendar, builder: (_, __) => const CalendarScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.profile, builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),

      // ---- secondary screens (root navigator, no bottom nav) ---------------
      GoRoute(path: Routes.notifications, builder: (_, __) => const NotificationsScreen()),
      GoRoute(
        path: '/search',
        builder: (_, s) {
          final typeName = s.uri.queryParameters['type'];
          SearchItemType? type;
          for (final t in SearchItemType.values) {
            if (t.name == typeName) type = t;
          }
          return SearchScreen(initialType: type);
        },
      ),
      GoRoute(path: Routes.semesters, builder: (_, __) => const SemestersScreen()),
      GoRoute(path: Routes.semesterNew, builder: (_, __) => const SemesterFormScreen()),
      GoRoute(
        path: '/edit/semester/:id',
        builder: (_, s) => SemesterFormScreen(semesterId: _intParam(s, 'id')),
      ),
      GoRoute(
        path: '/semester/:id',
        builder: (_, s) => ArchivedSemesterScreen(semesterId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(path: Routes.data, builder: (_, __) => const DataManagementScreen()),
      GoRoute(path: Routes.profileEdit, builder: (_, __) => const ProfileEditScreen()),

      // Courses
      GoRoute(path: Routes.courseNew, builder: (_, __) => const CourseFormScreen()),
      GoRoute(
        path: '/edit/course/:id',
        builder: (_, s) => CourseFormScreen(courseId: _intParam(s, 'id')),
      ),
      GoRoute(
        path: '/course/:id',
        builder: (_, s) => CourseDetailsScreen(
          courseId: _intParam(s, 'id') ?? 0,
          initialTab: _intQuery(s, 'tab') ?? 0,
        ),
      ),

      // Timetable sessions
      GoRoute(
        path: '/new/session',
        builder: (_, s) => SessionFormScreen(
          courseId: _intQuery(s, 'courseId'),
          day: _intQuery(s, 'day'),
        ),
      ),
      GoRoute(
        path: '/edit/session/:id',
        builder: (_, s) => SessionFormScreen(sessionId: _intParam(s, 'id')),
      ),

      // Assignments
      GoRoute(
        path: '/assignment/:id',
        builder: (_, s) => AssignmentDetailScreen(assignmentId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(
        path: '/new/assignment',
        builder: (_, s) => AssignmentFormScreen(courseId: _intQuery(s, 'courseId')),
      ),
      GoRoute(
        path: '/edit/assignment/:id',
        builder: (_, s) => AssignmentFormScreen(assignmentId: _intParam(s, 'id')),
      ),

      // Projects & phases
      GoRoute(
        path: '/project/:id',
        builder: (_, s) => ProjectDetailScreen(projectId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(
        path: '/phase/:id',
        builder: (_, s) => ProjectDetailScreen.forPhase(phaseId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(
        path: '/new/project',
        builder: (_, s) => ProjectFormScreen(courseId: _intQuery(s, 'courseId')),
      ),
      GoRoute(
        path: '/edit/project/:id',
        builder: (_, s) => ProjectFormScreen(projectId: _intParam(s, 'id')),
      ),
      GoRoute(
        path: '/new/phase',
        builder: (_, s) => PhaseFormScreen(projectId: _intQuery(s, 'projectId')),
      ),
      GoRoute(
        path: '/edit/phase/:id',
        builder: (_, s) => PhaseFormScreen(phaseId: _intParam(s, 'id')),
      ),

      // Exams
      GoRoute(
        path: '/exam/:id',
        builder: (_, s) => ExamDetailScreen(examId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(
        path: '/new/exam',
        builder: (_, s) => ExamFormScreen(courseId: _intQuery(s, 'courseId')),
      ),
      GoRoute(
        path: '/edit/exam/:id',
        builder: (_, s) => ExamFormScreen(examId: _intParam(s, 'id')),
      ),

      // Events
      GoRoute(
        path: '/event/:id',
        builder: (_, s) => EventDetailScreen(eventId: _intParam(s, 'id') ?? 0),
      ),
      GoRoute(
        path: '/new/event',
        builder: (_, s) {
          final ms = _intQuery(s, 'date');
          return EventFormScreen(
            initialDate: ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms),
          );
        },
      ),
      GoRoute(
        path: '/edit/event/:id',
        builder: (_, s) => EventFormScreen(eventId: _intParam(s, 'id')),
      ),
    ],
  );
});
