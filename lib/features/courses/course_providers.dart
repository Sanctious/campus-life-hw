import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';

final courseSummariesProvider = StreamProvider.family<List<CourseSummary>, int>(
  (ref, semesterId) => ref.watch(courseRepositoryProvider).watchSummaries(semesterId),
);

/// Courses of the active semester (empty when there is none).
final activeCourseSummariesProvider = Provider<AsyncValue<List<CourseSummary>>>((ref) {
  final semester = ref.watch(activeSemesterProvider);
  return semester.when(
    data: (s) => s == null
        ? const AsyncData<List<CourseSummary>>(<CourseSummary>[])
        : ref.watch(courseSummariesProvider(s.id)),
    loading: () => const AsyncLoading<List<CourseSummary>>(),
    error: (e, st) => AsyncError<List<CourseSummary>>(e, st),
  );
});

/// Plain course rows of the active semester (for pickers in forms).
final activeCoursesProvider = Provider<List<Course>>((ref) {
  final summaries = ref.watch(activeCourseSummariesProvider).valueOrNull;
  return summaries == null ? const <Course>[] : [for (final s in summaries) s.course];
});

final courseDetailProvider = StreamProvider.family<CourseDetail?, int>(
  (ref, id) => ref.watch(courseRepositoryProvider).watchDetail(id),
);
