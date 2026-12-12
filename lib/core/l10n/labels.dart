import 'package:flutter/material.dart';

import '../../domain/enums.dart';
import '../theme/app_theme.dart';
import 'l10n_ext.dart';

/// Localized labels/icons/colours for domain enums, in one place.
extension DomainLabelsX on BuildContext {
  String examTypeLabel(ExamType type) {
    switch (type) {
      case ExamType.midterm:
        return l10n.examTypeMidterm;
      case ExamType.finalExam:
        return l10n.examTypeFinal;
      case ExamType.quiz:
        return l10n.examTypeQuiz;
    }
  }

  String eventCategoryLabel(EventCategory c) {
    switch (c) {
      case EventCategory.academic:
        return l10n.categoryAcademic;
      case EventCategory.workshop:
        return l10n.categoryWorkshop;
      case EventCategory.seminar:
        return l10n.categorySeminar;
      case EventCategory.cultural:
        return l10n.categoryCultural;
      case EventCategory.sports:
        return l10n.categorySports;
      case EventCategory.personal:
        return l10n.categoryPersonal;
      case EventCategory.other:
        return l10n.categoryOther;
    }
  }

  String calendarTypeLabel(CalendarItemType type) {
    switch (type) {
      case CalendarItemType.classSession:
        return l10n.typeClass;
      case CalendarItemType.assignment:
        return l10n.typeAssignment;
      case CalendarItemType.phase:
        return l10n.typePhase;
      case CalendarItemType.exam:
        return l10n.typeExam;
      case CalendarItemType.event:
        return l10n.typeEvent;
    }
  }

  String searchTypeLabel(SearchItemType type) {
    switch (type) {
      case SearchItemType.course:
        return l10n.typeCourse;
      case SearchItemType.assignment:
        return l10n.typeAssignment;
      case SearchItemType.project:
        return l10n.typeProject;
      case SearchItemType.exam:
        return l10n.typeExam;
      case SearchItemType.event:
        return l10n.typeEvent;
    }
  }

  /// Colour of an activity kind (calendar markers, search badges).
  Color activityColor(CalendarItemType type) {
    final t = tokens;
    switch (type) {
      case CalendarItemType.classSession:
        return t.outline;
      case CalendarItemType.assignment:
        return t.primary;
      case CalendarItemType.phase:
        return t.secondary;
      case CalendarItemType.exam:
        return t.tertiary;
      case CalendarItemType.event:
        return t.warning;
    }
  }

  Color searchTypeColor(SearchItemType type) {
    final t = tokens;
    switch (type) {
      case SearchItemType.course:
        return t.secondary;
      case SearchItemType.assignment:
        return t.primary;
      case SearchItemType.project:
        return t.tertiary;
      case SearchItemType.exam:
        return t.error;
      case SearchItemType.event:
        return t.warning;
    }
  }

  /// "۶۰ دقیقه قبل" / "1 day before" / "No reminder".
  String reminderLabel(int? minutes) {
    if (minutes == null) return l10n.reminderNone;
    if (minutes == 0) return l10n.reminderAtTime;
    if (minutes % 1440 == 0) return l10n.reminderDaysBefore(fmt.n(minutes ~/ 1440));
    if (minutes % 60 == 0) return l10n.reminderHoursBefore(fmt.n(minutes ~/ 60));
    return l10n.reminderMinutesBefore(fmt.n(minutes));
  }

  /// "۳ روز مانده" / "today" / "۲ روز گذشته".
  String daysLeftLabel(int days) {
    if (days == 0) return l10n.dueToday;
    if (days == 1) return l10n.dueTomorrow;
    if (days > 0) return l10n.daysLeft(fmt.n(days));
    return l10n.daysAgo(fmt.n(-days));
  }

  String weekdayFull(int canonical) => fmt.weekdayOfIndex(canonical);
}

IconData eventCategoryIcon(EventCategory c) {
  switch (c) {
    case EventCategory.academic:
      return Icons.school_rounded;
    case EventCategory.workshop:
      return Icons.handyman_rounded;
    case EventCategory.seminar:
      return Icons.co_present_rounded;
    case EventCategory.cultural:
      return Icons.theater_comedy_rounded;
    case EventCategory.sports:
      return Icons.sports_soccer_rounded;
    case EventCategory.personal:
      return Icons.person_pin_circle_rounded;
    case EventCategory.other:
      return Icons.event_rounded;
  }
}

IconData calendarTypeIcon(CalendarItemType type) {
  switch (type) {
    case CalendarItemType.classSession:
      return Icons.class_rounded;
    case CalendarItemType.assignment:
      return Icons.assignment_rounded;
    case CalendarItemType.phase:
      return Icons.account_tree_rounded;
    case CalendarItemType.exam:
      return Icons.quiz_rounded;
    case CalendarItemType.event:
      return Icons.celebration_rounded;
  }
}
