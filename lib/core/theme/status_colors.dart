import 'package:flutter/material.dart';

import '../../domain/status.dart';
import 'app_tokens.dart';

/// Foreground/background pair for one activity status.
@immutable
class StatusColorPair {
  const StatusColorPair(this.fg, this.bg);

  final Color fg;
  final Color bg;

  StatusColorPair lerp(StatusColorPair other, double t) =>
      StatusColorPair(Color.lerp(fg, other.fg, t)!, Color.lerp(bg, other.bg, t)!);
}

/// Theme extension with the `status-*-fg/bg` token pairs.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.notStarted,
    required this.inProgress,
    required this.completed,
    required this.overdue,
    required this.extended,
  });

  factory StatusColors.fromTokens(AppColorTokens t) => StatusColors(
        notStarted: StatusColorPair(t.statusNotStartedFg, t.statusNotStartedBg),
        inProgress: StatusColorPair(t.statusInProgressFg, t.statusInProgressBg),
        completed: StatusColorPair(t.statusCompletedFg, t.statusCompletedBg),
        overdue: StatusColorPair(t.statusOverdueFg, t.statusOverdueBg),
        extended: StatusColorPair(t.statusExtendedFg, t.statusExtendedBg),
      );

  final StatusColorPair notStarted;
  final StatusColorPair inProgress;
  final StatusColorPair completed;
  final StatusColorPair overdue;
  final StatusColorPair extended;

  StatusColorPair of(ActivityStatus status) {
    switch (status) {
      case ActivityStatus.notStarted:
        return notStarted;
      case ActivityStatus.inProgress:
        return inProgress;
      case ActivityStatus.completed:
        return completed;
      case ActivityStatus.overdue:
        return overdue;
      case ActivityStatus.extended:
        return extended;
    }
  }

  @override
  StatusColors copyWith({
    StatusColorPair? notStarted,
    StatusColorPair? inProgress,
    StatusColorPair? completed,
    StatusColorPair? overdue,
    StatusColorPair? extended,
  }) =>
      StatusColors(
        notStarted: notStarted ?? this.notStarted,
        inProgress: inProgress ?? this.inProgress,
        completed: completed ?? this.completed,
        overdue: overdue ?? this.overdue,
        extended: extended ?? this.extended,
      );

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      notStarted: notStarted.lerp(other.notStarted, t),
      inProgress: inProgress.lerp(other.inProgress, t),
      completed: completed.lerp(other.completed, t),
      overdue: overdue.lerp(other.overdue, t),
      extended: extended.lerp(other.extended, t),
    );
  }
}
