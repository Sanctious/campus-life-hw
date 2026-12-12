import 'package:campuslife/domain/status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final deadline = DateTime(2026, 11, 13, 23, 59);
  final before = DateTime(2026, 11, 10, 12);
  final after = DateTime(2026, 11, 14, 9);

  group('computeStatus', () {
    test('completed wins over everything, even past the deadline', () {
      expect(
        computeStatus(isCompleted: true, originalDeadline: deadline, doneCount: 0, now: after),
        ActivityStatus.completed,
      );
    });

    test('overdue when not completed and past the original deadline', () {
      expect(
        computeStatus(isCompleted: false, originalDeadline: deadline, doneCount: 2, now: after),
        ActivityStatus.overdue,
      );
    });

    test('extended when an extension exists and is still ahead', () {
      expect(
        computeStatus(
          isCompleted: false,
          originalDeadline: deadline,
          extendedDeadline: deadline.add(const Duration(days: 3)),
          doneCount: 1,
          now: after,
        ),
        ActivityStatus.extended,
      );
    });

    test('overdue when the extended deadline has passed too', () {
      expect(
        computeStatus(
          isCompleted: false,
          originalDeadline: deadline,
          extendedDeadline: deadline.add(const Duration(hours: 2)),
          doneCount: 1,
          now: after,
        ),
        ActivityStatus.overdue,
      );
    });

    test('in progress when at least one checklist item is done', () {
      expect(
        computeStatus(isCompleted: false, originalDeadline: deadline, doneCount: 1, now: before),
        ActivityStatus.inProgress,
      );
    });

    test('not started otherwise', () {
      expect(
        computeStatus(isCompleted: false, originalDeadline: deadline, doneCount: 0, now: before),
        ActivityStatus.notStarted,
      );
    });

    test('exactly at the deadline is not yet overdue', () {
      expect(
        computeStatus(isCompleted: false, originalDeadline: deadline, doneCount: 0, now: deadline),
        ActivityStatus.notStarted,
      );
    });
  });

  group('effectiveDeadline', () {
    test('uses the extension when present', () {
      final ext = deadline.add(const Duration(days: 1));
      expect(effectiveDeadline(deadline, ext), ext);
      expect(effectiveDeadline(deadline, null), deadline);
    });
  });

  group('progress', () {
    test('done / total', () {
      expect(progressOf(done: 2, total: 3), closeTo(0.6667, 0.001));
      expect(progressOf(done: 0, total: 0), 0);
      expect(progressOf(done: 0, total: 0, isCompleted: true), 1);
      expect(progressOf(done: 5, total: 3), 1);
    });

    test('project progress aggregates every task of every phase', () {
      final value = aggregateProgress(const [
        PhaseProgressInput(done: 2, total: 3, isCompleted: false),
        PhaseProgressInput(done: 0, total: 2, isCompleted: false),
        PhaseProgressInput(done: 0, total: 0, isCompleted: true),
      ]);
      // (2 + 0 + 1) / (3 + 2 + 1)
      expect(value, closeTo(0.5, 0.0001));
    });

    test('a completed phase counts all its tasks as done', () {
      final value = aggregateProgress(const [
        PhaseProgressInput(done: 1, total: 4, isCompleted: true),
      ]);
      expect(value, 1);
    });

    test('no phases means zero progress', () {
      expect(aggregateProgress(const []), 0);
    });
  });

  group('reminderFireTime', () {
    test('deadline minus lead time', () {
      expect(
        reminderFireTime(deadline: deadline, leadMinutes: 60, now: before),
        deadline.subtract(const Duration(minutes: 60)),
      );
    });

    test('never in the past', () {
      expect(reminderFireTime(deadline: deadline, leadMinutes: 60, now: after), isNull);
    });

    test('null lead time means no reminder', () {
      expect(reminderFireTime(deadline: deadline, leadMinutes: null, now: before), isNull);
    });
  });

  group('daysUntil', () {
    test('counts calendar days', () {
      expect(daysUntil(DateTime(2026, 11, 15, 1), DateTime(2026, 11, 14, 23)), 1);
      expect(daysUntil(DateTime(2026, 11, 14, 8), DateTime(2026, 11, 14, 23)), 0);
      expect(daysUntil(DateTime(2026, 11, 12), DateTime(2026, 11, 14)), -2);
    });
  });
}
