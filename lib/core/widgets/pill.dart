import 'package:flutter/material.dart';

import '../../domain/status.dart';
import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Small rounded badge (credits tag, extension badge, course code badge …).
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.border,
    this.icon,
    this.padding = const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 3),
    this.style,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color? border;
  final IconData? icon;
  final EdgeInsetsGeometry padding;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final textStyle = (style ?? context.text.labelMedium)?.copyWith(color: foreground);
    // A single Text.rich (no Flexible) works under bounded and unbounded
    // widths alike: it ellipsizes when constrained, hugs its content otherwise.
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: border == null ? null : Border.all(color: border!),
      ),
      child: Text.rich(
        TextSpan(children: [
          if (icon != null) ...[
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(icon, size: 13, color: foreground),
            ),
            const TextSpan(text: ' '),
          ],
          TextSpan(text: label),
        ]),
        style: textStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

String statusLabel(AppLocalizations l10n, ActivityStatus status) {
  switch (status) {
    case ActivityStatus.notStarted:
      return l10n.statusNotStarted;
    case ActivityStatus.inProgress:
      return l10n.statusInProgress;
    case ActivityStatus.completed:
      return l10n.statusCompleted;
    case ActivityStatus.overdue:
      return l10n.statusOverdue;
    case ActivityStatus.extended:
      return l10n.statusExtended;
  }
}

IconData statusIcon(ActivityStatus status) {
  switch (status) {
    case ActivityStatus.notStarted:
      return Icons.radio_button_unchecked_rounded;
    case ActivityStatus.inProgress:
      return Icons.timelapse_rounded;
    case ActivityStatus.completed:
      return Icons.check_circle_rounded;
    case ActivityStatus.overdue:
      return Icons.warning_amber_rounded;
    case ActivityStatus.extended:
      return Icons.update_rounded;
  }
}

/// Status badge with the `status-*-fg/bg` tokens. For "Extended" an optional
/// [label] such as "تمدید تا ۲۵ آبان" replaces the generic text.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.label, this.showIcon = false});

  final ActivityStatus status;
  final String? label;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final pair = context.statusColors.of(status);
    return Pill(
      label: label ?? statusLabel(context.l10n, status),
      foreground: pair.fg,
      background: pair.bg,
      border: pair.fg.withValues(alpha: 0.28),
      icon: showIcon ? statusIcon(status) : null,
    );
  }
}
