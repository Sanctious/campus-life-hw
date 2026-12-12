import 'package:flutter/widgets.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../data/db/app_database.dart';
import '../../domain/models.dart';

/// "شنبه و دوشنبه ۰۸:۰۰" — the weekly meeting summary of a course.
String sessionSummary(BuildContext context, List<TimetableSession> sessions) {
  if (sessions.isEmpty) return context.l10n.noSessions;
  final fmt = context.fmt;
  final sorted = [...sessions]..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
  final days = <int>[];
  for (final s in sorted) {
    if (!days.contains(s.dayOfWeek)) days.add(s.dayOfWeek);
  }
  final names = days.map(fmt.weekdayOfIndex).join(context.l10n.listAnd);
  return '$names ${fmt.hm(sorted.first.startTime)}';
}

/// "۳ تمرین فعال • فاز ۱ پروژه • ۱ آزمون" — the activity summary line.
String activitySummary(BuildContext context, CourseSummary s) {
  final l10n = context.l10n;
  final fmt = context.fmt;
  final parts = <String>[
    if (s.activeAssignments > 0) l10n.activeAssignmentsCount(fmt.n(s.activeAssignments)),
    if (s.currentPhaseLabel != null)
      l10n.projectPhaseShort(fmt.n(s.currentPhaseLabel!))
    else if (s.projectCount > 0)
      l10n.projectsCount(fmt.n(s.projectCount)),
    if (s.upcomingExams > 0) l10n.examsCount(fmt.n(s.upcomingExams)),
  ];
  return parts.isEmpty ? l10n.noActiveActivities : parts.join(' • ');
}
