import 'package:flutter/material.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/color_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pill.dart';
import '../../core/widgets/sections.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';

/// Badge for a work item: "تمدید تا ۲۵ آبان" when extended, else the status.
class WorkStatusBadge extends StatelessWidget {
  const WorkStatusBadge({super.key, required this.status, this.extendedDeadline});

  final ActivityStatus status;
  final DateTime? extendedDeadline;

  @override
  Widget build(BuildContext context) {
    if (status == ActivityStatus.extended && extendedDeadline != null) {
      return StatusChip(
        status: status,
        label: context.l10n.extendedUntil(context.fmt.dayMonth(extendedDeadline!)),
      );
    }
    return StatusChip(status: status);
  }
}

/// Component/Card/Assignment (dashboard "deadlines" list) — works for
/// assignments and project phases.
class WorkItemCard extends StatelessWidget {
  const WorkItemCard({super.key, required this.item, required this.now, this.onTap});

  final WorkItem item;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final status = item.statusAt(now);
    final color = ColorUtils.fromHex(item.course.colorHex);
    final progressText = item.totalCount == 0
        ? fmt.dayMonthTime(item.deadline)
        : l10n.progressOf(fmt.n(item.doneCount), fmt.n(item.totalCount));
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: context.text.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              WorkStatusBadge(status: status, extendedDeadline: item.extendedDeadline),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${item.isAssignment ? l10n.courseLabel(item.course.title) : item.project!.project.title}'
            ' • $progressText',
            style: context.text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          ProgressTrack(
            value: item.progress,
            color: status == ActivityStatus.overdue ? context.statusColors.overdue.fg : color,
          ),
        ],
      ),
    );
  }
}

/// AssignmentFullCard (SCR_03): title, official deadline + badge, checklist
/// with toggles, and the "extend" / "complete" actions.
class AssignmentFullCard extends StatelessWidget {
  const AssignmentFullCard({
    super.key,
    required this.view,
    required this.now,
    required this.onToggleItem,
    required this.onExtend,
    required this.onToggleComplete,
    required this.onOpen,
  });

  final AssignmentView view;
  final DateTime now;
  final void Function(int index, bool done) onToggleItem;
  final VoidCallback onExtend;
  final VoidCallback onToggleComplete;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final status = view.statusAt(now);
    final extended = context.statusColors.extended;
    final readOnly = view.readOnly;
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(view.assignment.title, style: context.text.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.officialDeadline(fmt.dayMonth(view.originalDeadline)),
                  style: context.text.bodySmall,
                ),
              ),
              WorkStatusBadge(status: status, extendedDeadline: view.extendedDeadline),
            ],
          ),
          if (view.checklist.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.checklistHeader(fmt.n(view.doneCount), fmt.n(view.totalCount)),
              style: context.text.labelMedium,
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < view.checklist.length; i++)
              ChecklistRow(
                title: view.checklist[i].title,
                done: view.checklist[i].isDone,
                onChanged: readOnly ? null : (v) => onToggleItem(i, v),
              ),
          ],
          const SizedBox(height: 8),
          ProgressTrack(value: view.progress),
          if (!readOnly) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                SmallActionButton(
                  label: view.assignment.isCompleted ? l10n.actionReopen : l10n.actionMarkDone,
                  icon: view.assignment.isCompleted ? Icons.replay_rounded : Icons.check_rounded,
                  foreground: view.assignment.isCompleted ? t.onSurfaceVariant : t.primary,
                  background: view.assignment.isCompleted ? t.surfaceVariant : t.primaryContainer,
                  onPressed: onToggleComplete,
                ),
                const Spacer(),
                if (!view.assignment.isCompleted)
                  SmallActionButton(
                    label: l10n.actionExtend,
                    icon: Icons.update_rounded,
                    foreground: extended.fg,
                    background: extended.bg,
                    border: extended.fg.withValues(alpha: 0.3),
                    onPressed: onExtend,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Checklist row: check icon at the start, text after it (QRow in SCR_03).
class ChecklistRow extends StatelessWidget {
  const ChecklistRow({super.key, required this.title, required this.done, this.onChanged, this.trailing});

  final String title;
  final bool done;
  final ValueChanged<bool>? onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      checked: done,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onChanged == null ? null : () => onChanged!(!done),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: done ? 20 : 18,
                color: done ? t.success : t.disabled,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: context.text.bodySmall?.copyWith(
                    color: done ? t.onSurface : t.onSurfaceVariant,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: t.onSurfaceVariant,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Component/Card/Project: team badge + phase badge, title, meta, track.
class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.view, required this.onTap});

  final ProjectView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final current = view.currentPhase;
    final teal = t.secondary;
    final meta = current == null
        ? l10n.projectAllPhasesDone
        : l10n.projectPhaseDue(view.course.title, fmt.dayMonth(current.deadline));
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Pill(
                label: view.project.isGroup ? l10n.projectGroup : l10n.projectSolo,
                foreground: t.tertiary,
                background: ColorUtils.tint(t.tertiary),
              ),
              const Spacer(),
              Pill(
                label: current == null
                    ? l10n.statusCompleted
                    : l10n.phaseOfTotal(fmt.n(current.phase.phaseNumber), fmt.n(view.phases.length)),
                foreground: teal,
                background: ColorUtils.tint(teal),
                border: teal.withValues(alpha: 0.35),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(view.project.title, style: context.text.titleSmall?.copyWith(fontSize: 14)),
          const SizedBox(height: 6),
          Text(meta, style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: ProgressTrack(value: view.progress, color: teal, height: 8)),
              const SizedBox(width: 8),
              Text(
                l10n.percent(fmt.n((view.progress * 100).round())),
                style: context.text.labelSmall?.copyWith(color: teal),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Colours of an exam-type badge.
(Color, Color) examTypeColors(BuildContext context, ExamType type) {
  final t = context.tokens;
  switch (type) {
    case ExamType.midterm:
      final p = context.statusColors.overdue;
      return (p.fg, p.bg);
    case ExamType.finalExam:
      return (t.tertiary, ColorUtils.tint(t.tertiary));
    case ExamType.quiz:
      return (t.secondary, ColorUtils.tint(t.secondary));
  }
}

/// Component/Card/Exam: countdown box at the end, info at the start.
class ExamCard extends StatelessWidget {
  const ExamCard({super.key, required this.view, required this.now, this.onTap});

  final ExamView view;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final days = daysUntil(view.date, now);
    final past = view.date.isBefore(now);
    final (badgeFg, badgeBg) = examTypeColors(context, view.type);
    final urgent = context.statusColors.overdue;
    final boxFg = past ? t.disabled : (days <= 7 ? urgent.fg : t.tertiary);
    final boxBg = past ? t.surfaceVariant : (days <= 7 ? urgent.bg : ColorUtils.tint(t.tertiary));
    final topics = view.topicList;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(
                  label: context.examTypeLabel(view.type),
                  foreground: badgeFg,
                  background: badgeBg,
                ),
                const SizedBox(height: 8),
                Text(view.exam.title, style: context.text.titleSmall?.copyWith(fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '${fmt.weekdayDayMonth(view.date)} • ${l10n.atTime(fmt.time(view.date))} • ${view.exam.classroom}',
                  style: context.text.bodySmall,
                ),
                if (topics.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.topicLabel(topics.join(l10n.listSeparator)),
                    style: context.text.labelMedium?.copyWith(color: t.onSurfaceVariant),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: ProgressTrack(value: view.exam.prepPercent / 100, color: t.tertiary)),
                    const SizedBox(width: 8),
                    Text(
                      l10n.prepPercent(fmt.n(view.exam.prepPercent)),
                      style: context.text.labelSmall?.copyWith(color: t.tertiary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: boxBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: boxFg.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                Text(
                  past ? '—' : fmt.n(days),
                  style: context.text.headlineLarge?.copyWith(
                    fontFamily: AppFonts.latin,
                    color: boxFg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  past ? l10n.examDone : (days == 0 ? l10n.dueToday : l10n.daysRemainingShort),
                  textAlign: TextAlign.center,
                  style: context.text.labelMedium?.copyWith(color: boxFg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Class session card (ClassCard in SCR_01, Slot in SCR_04,
/// Component/Card/TimetableSession).
class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.view,
    this.onTap,
    this.live = false,
    this.showRange = true,
    this.dayLabel,
  });

  final SessionView view;
  final VoidCallback? onTap;
  final bool live;

  /// Optional weekday shown above the time (course overview).
  final String? dayLabel;

  /// "۰۸:۰۰ - ۱۰:۰۰" (timetable) vs a start-time tag (dashboard).
  final bool showRange;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final color = ColorUtils.fromHex(view.course.colorHex);
    final s = view.session;
    final completed = context.statusColors.completed;
    return AppCard(
      onTap: onTap,
      borderColor: live ? color.withValues(alpha: 0.45) : null,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccentBar(color: color, height: null),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    view.course.title,
                    style: context.text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.classroom} • ${view.course.instructor}',
                    style: context.text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (s.topic != null && s.topic!.isNotEmpty)
                    Text(
                      l10n.topicLabel(s.topic!),
                      style: context.text.labelSmall?.copyWith(color: color),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (view.hasConflict)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 14, color: t.warning),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.timetableConflict,
                              style: context.text.labelSmall?.copyWith(color: t.warning),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (live)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Pill(
                      label: l10n.liveClass,
                      foreground: completed.fg,
                      background: completed.bg,
                      style: context.text.labelSmall,
                    ),
                  ),
                if (dayLabel != null)
                  Text(dayLabel!, style: context.text.labelSmall),
                if (showRange)
                  Text(
                    '${fmt.hm(s.startTime)} - ${fmt.hm(s.endTime)}',
                    style: context.text.labelMedium?.copyWith(color: color),
                  )
                else
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: ColorUtils.tint(color),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      fmt.hm(s.startTime),
                      style: context.text.labelMedium?.copyWith(color: color),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
