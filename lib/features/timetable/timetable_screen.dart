import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/color_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';
import '../activities/activity_cards.dart';

final timetableProvider = StreamProvider<List<SessionView>>(
  (ref) => ref.watch(courseRepositoryProvider).watchTimetable(),
);

/// SCR_04_Timetable: Saturday→Friday day selector + the day's sessions,
/// with a "current time" line, overlap warnings and a full-week grid view.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  int? _day;
  bool _weekView = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final now = ref.watch(nowProvider);
    final todayIndex = DateUtilsX.dayIndexOf(now);
    final day = _day ?? todayIndex;
    final semester = ref.watch(activeSemesterProvider).valueOrNull;
    final async = ref.watch(timetableProvider);

    return Scaffold(
      floatingActionButton: semester == null
          ? null
          : FloatingActionButton(
              heroTag: null, // several tabs keep a FAB alive at once
              tooltip: l10n.sessionAdd,
              onPressed: () => context.push(Routes.sessionNew(day: day)),
              child: const Icon(Icons.add_rounded),
            ),
      body: Column(
        children: [
          AppTopBar(
            title: l10n.timetableTitle,
            subtitle: semester?.title ?? l10n.noActiveSemester,
            actions: [
              IconButton(
                tooltip: _weekView ? l10n.timetableDayView : l10n.timetableWeekView,
                icon: Icon(
                  _weekView ? Icons.view_agenda_outlined : Icons.calendar_view_week_rounded,
                  color: t.primary,
                ),
                onPressed: () => setState(() => _weekView = !_weekView),
              ),
            ],
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (sessions) {
                if (semester == null) {
                  return EmptyState(
                    icon: Icons.event_note_rounded,
                    title: l10n.noActiveSemester,
                    message: l10n.noActiveSemesterMessage,
                    actionLabel: l10n.semesterCreate,
                    onAction: () => context.push(Routes.semesterNew),
                  );
                }
                if (sessions.isEmpty) {
                  return EmptyState(
                    icon: Icons.calendar_view_week_rounded,
                    title: l10n.timetableEmptyTitle,
                    message: l10n.timetableEmptyMessage,
                    actionLabel: l10n.actionGetStarted,
                    onAction: () => context.push(Routes.sessionNew(day: day)),
                  );
                }
                if (_weekView) {
                  return _WeekGrid(sessions: sessions, todayIndex: todayIndex);
                }
                return _DayList(
                  sessions: sessions,
                  day: day,
                  isToday: day == todayIndex,
                  now: now,
                  onDay: (d) => setState(() => _day = d),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  const _DayList({
    required this.sessions,
    required this.day,
    required this.isToday,
    required this.now,
    required this.onDay,
  });

  final List<SessionView> sessions;
  final int day;
  final bool isToday;
  final DateTime now;
  final ValueChanged<int> onDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final ofDay = sessions.where((s) => s.session.dayOfWeek == day).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final nowMinutes = now.hour * 60 + now.minute;

    final children = <Widget>[];
    var lineInserted = !isToday;
    for (final s in ofDay) {
      if (!lineInserted && nowMinutes < s.startMinutes) {
        children.add(_NowLine(label: l10n.currentTime(fmt.time(now))));
        lineInserted = true;
      }
      final live = isToday && nowMinutes >= s.startMinutes && nowMinutes < s.endMinutes;
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
        child: SessionCard(
          view: s,
          live: live,
          onTap: () => context.push(Routes.sessionEdit(s.session.id)),
        ),
      ));
    }
    if (!lineInserted && ofDay.isNotEmpty) {
      children.add(_NowLine(label: l10n.currentTime(fmt.time(now))));
    }

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
      children: [
        Row(
          children: [
            for (final d in Weekday.all) ...[
              if (d != Weekday.saturday) const SizedBox(width: 6),
              Expanded(
                child: _DayPill(
                  label: fmt.weekdayCompactOfIndex(d),
                  selected: d == day,
                  hasSessions: sessions.any((s) => s.session.dayOfWeek == d),
                  onTap: () => onDay(d),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        if (ofDay.isEmpty)
          EmptyState(
            compact: true,
            icon: Icons.free_breakfast_outlined,
            title: l10n.timetableNoClassesDay(fmt.weekdayOfIndex(day)),
            message: l10n.timetableNoClassesDayMessage,
          )
        else
          ...children,
        if (ofDay.any((s) => s.hasConflict))
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: t.warning),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(l10n.timetableConflictHint, style: context.text.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.selected,
    required this.hasSessions,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool hasSessions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? t.primary : t.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: selected ? t.primary : t.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: context.text.labelMedium?.copyWith(
                      color: selected ? t.onPrimary : t.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasSessions
                        ? (selected ? t.onPrimary : t.primary)
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "زمان جاری ۱۲:۰۲" red line between sessions.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Row(
        children: [
          Text(label, style: context.text.labelSmall?.copyWith(color: t.error)),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 2, color: t.error)),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: t.error, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

/// Whole week at a glance: one column per day (Saturday → Friday).
class _WeekGrid extends StatelessWidget {
  const _WeekGrid({required this.sessions, required this.todayIndex});

  final List<SessionView> sessions;
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final t = context.tokens;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final d in Weekday.all)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: d == todayIndex ? t.primary : t.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: d == todayIndex ? t.primary : t.outlineVariant),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          fmt.weekdayShortOfIndex(d),
                          style: context.text.labelMedium?.copyWith(
                            color: d == todayIndex ? t.onPrimary : t.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final s in (sessions.where((x) => x.session.dayOfWeek == d).toList()
                      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes))))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _GridBlock(view: s),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GridBlock extends StatelessWidget {
  const _GridBlock({required this.view});

  final SessionView view;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final color = ColorUtils.fromHex(view.course.colorHex);
    return AppCard(
      radius: AppRadius.sm,
      elevated: false,
      color: ColorUtils.tint(color, alpha: 0.12),
      borderColor: view.hasConflict ? context.tokens.warning : color.withValues(alpha: 0.4),
      padding: const EdgeInsets.all(4),
      onTap: () => context.push(Routes.sessionEdit(view.session.id)),
      semanticLabel: '${view.course.title} ${view.session.startTime}',
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              fmt.hm(view.session.startTime),
              style: context.text.labelSmall?.copyWith(color: color),
            ),
          ),
          Text(
            view.course.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.text.labelSmall?.copyWith(fontSize: 9, color: context.tokens.onSurface),
          ),
        ],
      ),
    );
  }
}
