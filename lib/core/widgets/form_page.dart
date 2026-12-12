import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'app_top_bar.dart';
import 'buttons.dart';
import 'feedback.dart';

/// Shared layout for create/edit screens: top bar with back (+ delete),
/// a scrolling form, and a sticky primary "save" button.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
    this.subtitle,
    this.saving = false,
    this.onDelete,
    this.deleteConfirmTitle,
    this.deleteConfirmMessage,
    this.saveLabel,
  });

  final String title;
  final String? subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool saving;
  final Future<void> Function()? onDelete;
  final String? deleteConfirmTitle;
  final String? deleteConfirmMessage;
  final String? saveLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    return Scaffold(
      body: Column(
        children: [
          AppTopBar(
            title: title,
            subtitle: subtitle,
            showBack: true,
            actions: [
              if (onDelete != null)
                IconButton(
                  tooltip: l10n.actionDelete,
                  icon: Icon(Icons.delete_outline_rounded, color: t.error),
                  onPressed: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: deleteConfirmTitle ?? l10n.deleteConfirmTitle,
                      message: deleteConfirmMessage ?? l10n.deleteConfirmMessage,
                      confirmLabel: l10n.actionDelete,
                      icon: Icons.delete_outline_rounded,
                    );
                    if (ok) await onDelete!();
                  },
                ),
            ],
          ),
          Expanded(
            child: Form(
              key: formKey,
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.s16),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: t.surface,
                border: Border(top: BorderSide(color: t.outlineVariant)),
              ),
              child: PrimaryButton(
                label: saveLabel ?? l10n.actionSave,
                icon: Icons.check_rounded,
                loading: saving,
                onPressed: onSave,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps a form section with a small heading.
class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.text.titleSmall?.copyWith(fontSize: 14)),
          const SizedBox(height: AppSpacing.s8),
          child,
        ],
      );
}
