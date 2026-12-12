import '../core/utils/num_utils.dart';

/// Computed activity status (never stored; Schema §2.4 note, Overview §9.1).
enum ActivityStatus { notStarted, inProgress, completed, overdue, extended }

/// The deadline that currently applies: the extension if any, else the original.
DateTime effectiveDeadline(DateTime original, DateTime? extended) => extended ?? original;

/// Derives the status of an assignment or project phase.
///
/// Rules, evaluated in order:
/// 1. Completed  — `isCompleted`
/// 2. Overdue    — not completed and `now > (extended ?? original)`
/// 3. Extended   — not completed, has an extension and `now <= extended`
/// 4. In progress — not completed and at least one checklist item done
/// 5. Not started — otherwise
///
/// A completed item is never overdue. [now] is a parameter so the function
/// stays pure and testable.
ActivityStatus computeStatus({
  required bool isCompleted,
  required DateTime originalDeadline,
  DateTime? extendedDeadline,
  required int doneCount,
  required DateTime now,
}) {
  if (isCompleted) return ActivityStatus.completed;
  final deadline = effectiveDeadline(originalDeadline, extendedDeadline);
  if (now.isAfter(deadline)) return ActivityStatus.overdue;
  if (extendedDeadline != null) return ActivityStatus.extended;
  if (doneCount > 0) return ActivityStatus.inProgress;
  return ActivityStatus.notStarted;
}

/// Progress of a checklist in [0, 1]. An empty checklist counts as 0, or 1
/// when the item itself is marked completed.
double progressOf({required int done, required int total, bool isCompleted = false}) {
  if (total <= 0) return isCompleted ? 1 : 0;
  final value = done / total;
  if (value < 0) return 0;
  if (value > 1) return 1;
  return value;
}

/// One phase's contribution to a project's progress.
class PhaseProgressInput {
  const PhaseProgressInput({required this.done, required this.total, required this.isCompleted});

  final int done;
  final int total;
  final bool isCompleted;
}

/// Aggregate project progress over its phases: all done tasks / all tasks.
/// A phase without tasks counts as one unit (done when the phase is completed).
double aggregateProgress(Iterable<PhaseProgressInput> phases) {
  var done = 0;
  var total = 0;
  for (final p in phases) {
    if (p.total <= 0) {
      total += 1;
      if (p.isCompleted) done += 1;
    } else {
      total += p.total;
      done += p.isCompleted ? p.total : p.done.clampInt(0, p.total);
    }
  }
  return total == 0 ? 0 : done / total;
}

/// Calendar days left until [target] (0 = today, negative = past).
int daysUntil(DateTime target, DateTime now) {
  final a = DateTime.utc(now.year, now.month, now.day);
  final b = DateTime.utc(target.year, target.month, target.day);
  return b.difference(a).inDays;
}

/// Reminder fire time, or null when it would be in the past (never schedule
/// in the past) or when no lead time is set.
DateTime? reminderFireTime({
  required DateTime deadline,
  required int? leadMinutes,
  required DateTime now,
}) {
  if (leadMinutes == null || leadMinutes < 0) return null;
  final fireAt = deadline.subtract(Duration(minutes: leadMinutes));
  if (!fireAt.isAfter(now)) return null;
  return fireAt;
}
