import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'buttons.dart';

/// Empty state (page 04 "Empty States & Illustrations"): circle graphic,
/// title, message and an optional CTA.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final circle = compact ? 72.0 : 112.0;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? AppSpacing.s16 : AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: circle,
              height: circle,
              decoration: BoxDecoration(color: t.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, size: circle * 0.4, color: t.primary),
            ),
            SizedBox(height: compact ? AppSpacing.s12 : AppSpacing.s20),
            Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.s8),
            Text(
              message,
              style: context.text.bodySmall?.copyWith(fontSize: 12),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: compact ? AppSpacing.s12 : AppSpacing.s20),
              PrimaryButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
                height: 42,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centered spinner for loading states.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.s32),
          child: CircularProgressIndicator(),
        ),
      );
}

/// Shown when a provider fails.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: context.l10n.errorTitle,
        message: error.toString(),
      );
}

/// Shown when a detail screen's item no longer exists (e.g. just deleted).
class NotFoundView extends StatelessWidget {
  const NotFoundView({super.key});

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.search_off_rounded,
        title: context.l10n.notFoundTitle,
        message: context.l10n.notFoundMessage,
      );
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      action: actionLabel == null || onAction == null
          ? null
          : SnackBarAction(label: actionLabel, onPressed: onAction),
    ));
}

/// Confirmation modal in the style of SCR_Sup_05_EndSemesterConfirmModal.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = true,
  IconData icon = Icons.warning_amber_rounded,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final t = ctx.tokens;
      final danger = ctx.statusColors.overdue;
      return Dialog(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppSpacing.s24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: t.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: destructive ? danger.bg : t.primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (destructive ? danger.fg : t.primary).withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(icon, color: destructive ? danger.fg : t.primary, size: 22),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(title, style: ctx.text.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.s8),
              Text(
                message,
                style: ctx.text.bodySmall?.copyWith(fontSize: 12, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s20),
              Row(
                children: [
                  Expanded(
                    flex: 14,
                    child: PrimaryButton(
                      label: cancelLabel ?? ctx.l10n.actionCancel,
                      variant: AppButtonVariant.outline,
                      height: 42,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    flex: 17,
                    child: PrimaryButton(
                      label: confirmLabel,
                      variant: destructive ? AppButtonVariant.destructive : AppButtonVariant.primary,
                      height: 42,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Bottom sheet chrome used by every sheet (handle + title + close).
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({super.key, required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Row(
                children: [
                  Expanded(child: Text(title, style: context.text.titleMedium)),
                  IconButton(
                    tooltip: context.l10n.actionClose,
                    icon: Icon(Icons.close_rounded, color: t.onSurfaceVariant, size: 20),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                Text(subtitle!, style: context.text.titleSmall?.copyWith(color: t.primary)),
                const SizedBox(height: AppSpacing.s8),
              ],
              const SizedBox(height: AppSpacing.s8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a list of options in a bottom sheet and returns the chosen value.
Future<T?> showOptionsSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final t = ctx.tokens;
      return SheetScaffold(
        title: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final o in options)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                child: Material(
                  color: o.$1 == selected ? t.primaryContainer : t.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: o.$1 == selected ? t.primary : t.outlineVariant),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => Navigator.of(ctx).pop(o.$1),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              o.$2,
                              style: ctx.text.bodyMedium?.copyWith(
                                color: o.$1 == selected ? t.primary : t.onSurface,
                                fontWeight: o.$1 == selected ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (o.$1 == selected) Icon(Icons.check_rounded, color: t.primary, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Asks for one line of text (e.g. a new task). Returns null when cancelled.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required String confirmLabel,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(title: title, hint: hint, confirmLabel: confirmLabel),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({required this.title, required this.hint, required this.confirmLabel});

  final String title;
  final String hint;
  final String confirmLabel;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.tokens.surface,
      surfaceTintColor: Colors.transparent,
      title: Text(widget.title, style: context.text.titleMedium),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: context.text.bodyMedium,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.actionCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
