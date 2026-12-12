import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/models.dart';

final assignmentsOfCourseProvider = StreamProvider.family<List<AssignmentView>, int>(
  (ref, courseId) => ref.watch(activityRepositoryProvider).watchAssignmentsOfCourse(courseId),
);

final projectsOfCourseProvider = StreamProvider.family<List<ProjectView>, int>(
  (ref, courseId) => ref.watch(activityRepositoryProvider).watchProjectsOfCourse(courseId),
);

final examsOfCourseProvider = StreamProvider.family<List<ExamView>, int>(
  (ref, courseId) => ref.watch(activityRepositoryProvider).watchExamsOfCourse(courseId),
);

final assignmentProvider = StreamProvider.family<AssignmentView?, int>(
  (ref, id) => ref.watch(activityRepositoryProvider).watchAssignment(id),
);

final projectProvider = StreamProvider.family<ProjectView?, int>(
  (ref, id) => ref.watch(activityRepositoryProvider).watchProject(id),
);

final phaseProvider = StreamProvider.family<PhaseView?, int>(
  (ref, id) => ref.watch(activityRepositoryProvider).watchPhase(id),
);

final examProvider = StreamProvider.family<ExamView?, int>(
  (ref, id) => ref.watch(activityRepositoryProvider).watchExam(id),
);

/// Resolves a phase to its project (calendar/notification links).
final phaseProjectIdProvider = FutureProvider.family<int?, int>(
  (ref, phaseId) => ref.watch(overviewRepositoryProvider).projectIdOfPhase(phaseId),
);
