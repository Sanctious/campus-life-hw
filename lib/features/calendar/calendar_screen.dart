import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/calendar_math.dart';
import '../../core/utils/color_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/month_grid.dart';
import '../../core/widgets/sections.dart';
import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';

final calendarDataProvider = StreamProvider<CalendarData>(
  (ref) => ref.watch(overviewRepositoryProvider).watchCalendar(),
);

/// Calendar filter: activity kinds + optional course (Tier 2).
@immutable
class CalendarFilter {
  const CalendarFilter({this.types = allTypes, this.courseId});

  static const Set<CalendarItemType> allTypes = {
    CalendarItemType.classSession,
    CalendarItemType.assignment,
    CalendarItemType.phase,
    CalendarItemType.exam,
    CalendarItemType.event,
  };

  final Set<CalendarItemType> types;
  final int? courseId;

  bool get isActive => types.length != CalendarItemType.values.length || courseId != null;

  bool accepts(CalendarItemType type, int? itemCourseId) =>
      types.contains(type) && (courseId == null || itemCourseId == courseId);

  CalendarFilter copyWith({Set<CalendarItemType>? types, int? courseId, bool clearCourse = false}) =>
      CalendarFilter(
        types: types ?? this.types,
        courseId: clearCourse ? null : (courseId ?? this.courseId),
      );
}

final calendarFilterProvider = StateProvider<CalendarFilter>((ref) => const CalendarFilter());

/// One row of the day agenda (dated item or class session).
class _AgendaEntry {
  const _AgendaEntry({
    required this.type,
    required this.title,
    required this.time,
    required this.route,
    this.subtitle,
    this.color,
    this.done = false,
  });

  final CalendarItemType type;
  final String title;
  final String? subtitle;
  final DateTime time;
  final String route;
  final Color? color;
  final bool done;
}

/// SCR_05_Calendar: month/week views in the display calendar (Solar Hijri in
/// FA), today + selected day, coloured markers, day agenda, filters.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime? _selected;
  CalendarMonth? _month;
  DateTime? _weekStart;
  bool _weekView = false;

  String _routeFor(CalendarItem i) {
    switch (i.type) {
      case CalendarItemType.classSession:
        return Routes.course(i.courseId ?? i.id);
      case CalendarItemType.assignment:
        return Routes.assignment(i.id);
      case CalendarItemType.phase:
        return Routes.project(i.id);
      case CalendarItemType.exam:
        return Routes.exam(i.id);
      case CalendarItemType.event:
        return Routes.event(i.id);
    }
  }

  List<_AgendaEntry> _entriesFor(DateTime day, CalendarData data, CalendarFilter filter) {
    final entries = <_AgendaEntry>[
      for (final i in data.items)
        if (DateUtilsX.isSameDay(i.start, day) && filter.accepts(i.type, i.courseId))
          _AgendaEntry(
            type: i.type,
            title: i.title,
            subtitle: i.subtitle,
            time: i.start,
            route: _routeFor(i),
            color: i.colorHex == null ? null : ColorUtils.fromHex(i.colorHex!),
            done: i.isDone,
          ),
    ];
    final semester = data.semester;
    final inSemester = semester == null ||
        (!day.isBefore(DateUtilsX.dateOnly(DateUtilsX.fromMs(semester.startDate))) &&
            !day.isAfter(DateUtilsX.fromMs(semester.endDate)));
    if (inSemester && filter.types.contains(CalendarItemType.classSession)) {
      final index = DateUtilsX.dayIndexOf(day);
      for (final s in data.sessions) {
        if (s.session.dayOfWeek != index) continue;
        if (filter.courseId != null && s.course.id != filter.courseId) continue;
        entries.add(_AgendaEntry(
          type: CalendarItemType.classSession,
          title: context.l10n.classOf(s.course.title),
          subtitle: s.session.classroom,
          time: DateUtilsX.atMinutes(day, s.startMinutes),
          route: Routes.course(s.course.id),
          color: ColorUtils.fromHex(s.course.colorHex),
        ));
      }
    }
    entries.sort((a, b) => a.time.compareTo(b.time));
    return entries;
  }

  List<Color> _markers(DateTime day, CalendarData data, CalendarFilter filter) {
    final types = <CalendarItemType>{};
    for (final i in data.items) {
      if (DateUtilsX.isSameDay(i.start, day) && filter.accepts(i.type, i.courseId)) types.add(i.type);
    }
    return [for (final t in CalendarItemType.values) if (types.contains(t)) context.activityColor(t)];
  }

  Future<void> _openFilter(CalendarData data) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(courses: data.courses),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final math = fmt.math;
    final today = ref.watch(todayProvider);
    final firstDay = ref.watch(settingsProvider.select((s) => s.firstDayOfWeek));
    final filter = ref.watch(calendarFilterProvider);
    final selected = _selected ?? today;
    final month = _month ?? math.monthOf(selected);
    final weekStart = _weekStart ?? DateUtilsX.startOfWeek(selected, firstDayIndex: firstDay);
    final async = ref.watch(calendarDataProvider);
    final calendarName = context.isFa ? l10n.calendarJalali : l10n.calendarGregorian;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: null, // several tabs keep a FAB alive at once
        tooltip: l10n.eventAdd,
        onPressed: () => context.push(Routes.eventNew(date: DateUtilsX.atMinutes(selected, 10 * 60))),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          AppTopBar(
            title: l10n.calendarTitle,
            subtitle: '${fmt.monthTitle(month)} • $calendarName',
            actions: [
              RoundIconButton(
                icon: Icons.filter_list_rounded,
                tooltip: l10n.calendarFilter,
                badge: filter.isActive,
                onPressed: () {
                  final data = async.valueOrNull;
                  if (data != null) _openFilter(data);
                },
              ),
            ],
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (data) {
                final entries = _entriesFor(selected, data, filter);
                return ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
                  children: [
                    AppCard(
                      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 10),
                      child: Column(
                        children: [
                          MonthNavigator(
                            title: _weekView
                                ? '${fmt.dayMonth(weekStart)} – ${fmt.dayMonth(DateUtilsX.addDays(weekStart, 6))}'
                                : fmt.monthTitle(month),
                            onPrevious: () => setState(() {
                              if (_weekView) {
                                _weekStart = DateUtilsX.addDays(weekStart, -7);
                              } else {
                                _month = math.addMonths(month, -1);
                              }
                            }),
                            onNext: () => setState(() {
                              if (_weekView) {
                                _weekStart = DateUtilsX.addDays(weekStart, 7);
                              } else {
                                _month = math.addMonths(month, 1);
                              }
                            }),
                          ),
                          Padding(
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                            child: SegmentedTabs(
                              labels: [l10n.calendarMonthView, l10n.calendarWeekView],
                              selectedIndex: _weekView ? 1 : 0,
                              onChanged: (i) => setState(() {
                                _weekView = i == 1;
                                _weekStart = DateUtilsX.startOfWeek(selected, firstDayIndex: firstDay);
                                _month = math.monthOf(selected);
                              }),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          WeekdayHeader(firstDayIndex: firstDay),
                          const SizedBox(height: 4),
                          if (_weekView)
                            WeekStrip(
                              weekStart: weekStart,
                              today: today,
                              selected: selected,
                              markersFor: (d) => _markers(d, data, filter),
                              onSelect: (d) => setState(() => _selected = d),
                            )
                          else
                            MonthGrid(
                              month: month,
                              firstDayIndex: firstDay,
                              today: today,
                              selected: selected,
                              markersFor: (d) => _markers(d, data, filter),
                              onSelect: (d) => setState(() => _selected = d),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              _selected = today;
                              _month = math.monthOf(today);
                              _weekStart = DateUtilsX.startOfWeek(today, firstDayIndex: firstDay);
                            }),
                            child: Text(l10n.today),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    const _Legend(),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      l10n.agendaFor(fmt.weekdayDayMonth(selected)),
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    if (entries.isEmpty)
                      EmptyState(
                        compact: true,
                        icon: Icons.event_available_outlined,
                        title: l10n.agendaEmptyTitle,
                        message: l10n.agendaEmptyMessage,
                        actionLabel: l10n.eventAdd,
                        onAction: () => context.push(
                          Routes.eventNew(date: DateUtilsX.atMinutes(selected, 10 * 60)),
                        ),
                      ),
                    for (final e in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: _AgendaCard(entry: e, fallback: context.activityColor(e.type)),
                      ),
                    if (filter.isActive)
                      TextButton.icon(
                        onPressed: () =>
                            ref.read(calendarFilterProvider.notifier).state = const CalendarFilter(),
                        icon: Icon(Icons.filter_alt_off_outlined, color: t.primary),
                        label: Text(l10n.calendarClearFilter),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final type in CalendarItemType.values)
          if (type != CalendarItemType.classSession)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: context.activityColor(type), shape: BoxShape.circle),
                ),
                const SizedBox(width: 4),
                Text(context.calendarTypeLabel(type), style: context.text.labelSmall),
              ],
            ),
      ],
    );
  }
}

/// AgendaCard (SCR_05): colour bar + title at the start, time at the end.
class _AgendaCard extends StatelessWidget {
  const _AgendaCard({required this.entry, required this.fallback});

  final _AgendaEntry entry;
  final Color fallback;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final color = entry.color ?? fallback;
    final t = context.tokens;
    return AppCard(
      radius: AppRadius.md,
      onTap: () => context.push(entry.route),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccentBar(color: color, width: 4, height: null),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    entry.title,
                    style: context.text.titleSmall?.copyWith(
                      fontSize: 12,
                      decoration: entry.done ? TextDecoration.lineThrough : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Icon(calendarTypeIcon(entry.type), size: 12, color: context.activityColor(entry.type)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          [context.calendarTypeLabel(entry.type), if (entry.subtitle != null) entry.subtitle!]
                              .join(' • '),
                          style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: Text(
                fmt.time(entry.time),
                style: context.text.labelMedium?.copyWith(color: entry.done ? t.disabled : color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet({required this.courses});

  final List<Course> courses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(calendarFilterProvider);
    final notifier = ref.read(calendarFilterProvider.notifier);
    return SheetScaffold(
      title: l10n.calendarFilter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GroupLabel(l10n.filterByType),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in CalendarItemType.values)
                ChipPill(
                  label: context.calendarTypeLabel(type),
                  selected: filter.types.contains(type),
                  onTap: () {
                    final next = {...filter.types};
                    if (!next.remove(type)) next.add(type);
                    notifier.state = filter.copyWith(types: next);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          GroupLabel(l10n.filterByCourse),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChipPill(
                label: l10n.filterAll,
                selected: filter.courseId == null,
                onTap: () => notifier.state = filter.copyWith(clearCourse: true),
              ),
              for (final c in courses)
                ChipPill(
                  label: c.title,
                  selected: filter.courseId == c.id,
                  onTap: () => notifier.state = filter.copyWith(courseId: c.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          PrimaryButton(
            label: l10n.actionDone,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
