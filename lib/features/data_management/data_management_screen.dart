import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../data/backup/backup_codec.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';

final dataStatsProvider = StreamProvider<DataStats>((ref) {
  final backup = ref.watch(backupServiceProvider);
  return ref.watch(overviewRepositoryProvider).watchStats(fileSize: backup.databaseFileSize);
});

/// SCR_09_DataManagement: privacy banner, storage stats, JSON export (share
/// sheet), JSON import (validated + confirmed), reset to demo / wipe.
class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() => _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run(() async {
        final l10n = context.l10n;
        final file = await ref.read(backupServiceProvider).writeExportFile();
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/json')],
          subject: l10n.exportShareSubject,
        );
        if (mounted) showAppSnackBar(context, l10n.exportDone);
      });

  Future<void> _import() => _run(() async {
        final l10n = context.l10n;
        final picked = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
        if (picked == null || picked.files.isEmpty) return;
        final f = picked.files.first;
        final String content;
        if (f.bytes != null) {
          content = utf8.decode(f.bytes!, allowMalformed: true);
        } else if (f.path != null) {
          content = await File(f.path!).readAsString();
        } else {
          return;
        }
        final service = ref.read(backupServiceProvider);
        final BackupSnapshot snapshot;
        try {
          snapshot = service.parse(content);
        } on BackupFormatException catch (e) {
          if (mounted) showAppSnackBar(context, l10n.importInvalid(e.message));
          return;
        }
        if (!mounted) return;
        final fmt = context.fmt;
        final ok = await showConfirmDialog(
          context,
          title: l10n.importConfirmTitle,
          message: l10n.importConfirmMessage(
            fmt.n(snapshot.semesters.length),
            fmt.n(snapshot.courses.length),
            fmt.n(snapshot.recordCount),
          ),
          confirmLabel: l10n.importConfirm,
          icon: Icons.restore_rounded,
        );
        if (!ok) return;
        await service.restore(snapshot);
        await ref.read(reminderSyncProvider).resyncAll();
        if (mounted) showAppSnackBar(context, l10n.importDone);
      });

  Future<void> _resetDemo() => _run(() async {
        final l10n = context.l10n;
        final ok = await showConfirmDialog(
          context,
          title: l10n.resetDemoTitle,
          message: l10n.resetDemoMessage,
          confirmLabel: l10n.resetDemoConfirm,
          icon: Icons.restart_alt_rounded,
        );
        if (!ok) return;
        await ref.read(reminderSyncProvider).cancelAll();
        await ref.read(backupServiceProvider).resetToDemo();
        await ref.read(reminderSyncProvider).resyncAll();
        if (mounted) showAppSnackBar(context, l10n.resetDone);
      });

  Future<void> _wipe() => _run(() async {
        final l10n = context.l10n;
        final ok = await showConfirmDialog(
          context,
          title: l10n.wipeTitle,
          message: l10n.wipeMessage,
          confirmLabel: l10n.wipeConfirm,
          icon: Icons.delete_forever_outlined,
        );
        if (!ok) return;
        await ref.read(reminderSyncProvider).cancelAll();
        await ref.read(backupServiceProvider).wipe();
        if (mounted) showAppSnackBar(context, l10n.wipeDone);
      });

  String _size(int? bytes) {
    final fmt = context.fmt;
    final l10n = context.l10n;
    if (bytes == null) return '—';
    if (bytes < 1024 * 1024) return l10n.sizeKb(fmt.decimal(bytes / 1024, digits: 1));
    return l10n.sizeMb(fmt.decimal(bytes / (1024 * 1024), digits: 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final stats = ref.watch(dataStatsProvider).valueOrNull;
    final teal = t.secondary;

    Widget actionCard(String title, String body, Widget button) => AppCard(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.text.titleSmall),
              const SizedBox(height: 4),
              Text(body, style: context.text.bodySmall),
              const SizedBox(height: 10),
              button,
            ],
          ),
        );

    return Scaffold(
      body: Column(
        children: [
          AppTopBar(title: l10n.dataTitle, subtitle: l10n.dataSubtitle, showBack: true),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
              children: [
                AppCard(
                  color: teal.withValues(alpha: 0.08),
                  borderColor: teal,
                  elevated: false,
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
                  child: Row(
                    children: [
                      Icon(Icons.shield_outlined, color: teal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.privacyTitle, style: context.text.titleSmall?.copyWith(fontSize: 12, color: teal)),
                            Text(l10n.privacyBody, style: context.text.labelSmall?.copyWith(color: teal, fontWeight: FontWeight.w400)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                AppCard(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.storageTitle, style: context.text.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        stats == null
                            ? '…'
                            : l10n.storageBody(
                                _size(stats.fileBytes),
                                fmt.n(stats.totalRecords),
                                fmt.n(stats.courses),
                                fmt.n(stats.assignments),
                                fmt.n(stats.exams),
                                fmt.n(stats.events),
                              ),
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                actionCard(
                  l10n.exportTitle,
                  l10n.exportBody,
                  PrimaryButton(
                    label: l10n.exportButton,
                    icon: Icons.download_rounded,
                    height: 40,
                    onPressed: _busy ? null : _export,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                actionCard(
                  l10n.importTitle,
                  l10n.importBody,
                  PrimaryButton(
                    label: l10n.importButton,
                    icon: Icons.upload_file_rounded,
                    variant: AppButtonVariant.tonal,
                    height: 40,
                    onPressed: _busy ? null : _import,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                actionCard(
                  l10n.resetTitle,
                  l10n.resetBody,
                  Column(
                    children: [
                      PrimaryButton(
                        label: l10n.resetDemoConfirm,
                        icon: Icons.restart_alt_rounded,
                        variant: AppButtonVariant.warning,
                        height: 40,
                        onPressed: _busy ? null : _resetDemo,
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      PrimaryButton(
                        label: l10n.wipeConfirm,
                        icon: Icons.delete_forever_outlined,
                        variant: AppButtonVariant.destructive,
                        height: 40,
                        onPressed: _busy ? null : _wipe,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
