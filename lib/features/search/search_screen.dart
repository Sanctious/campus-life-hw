import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/digits.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/inputs.dart';
import '../../core/widgets/pill.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';

final searchIndexProvider = StreamProvider<List<SearchItem>>(
  (ref) => ref.watch(overviewRepositoryProvider).watchSearchIndex(),
);

/// Normalizes text for matching: lower-case, Latin digits, Arabic→Persian
/// letters, no zero-width non-joiners.
String normalizeForSearch(String input) => Digits.toLatin(input)
    .toLowerCase()
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll('‌', ' ')
    .trim();

/// SCR_10_GlobalSearch across courses, assignments, projects, exams, events.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialType});

  final SearchItemType? initialType;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _query = TextEditingController();
  late SearchItemType? _type = widget.initialType;
  String _q = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _route(SearchItem i) {
    switch (i.type) {
      case SearchItemType.course:
        return Routes.course(i.id);
      case SearchItemType.assignment:
        return Routes.assignment(i.id);
      case SearchItemType.project:
        return Routes.project(i.id);
      case SearchItemType.exam:
        return Routes.exam(i.id);
      case SearchItemType.event:
        return Routes.event(i.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final async = ref.watch(searchIndexProvider);
    final q = normalizeForSearch(_q);
    return Scaffold(
      body: Column(
        children: [
          AppTopBar(title: l10n.searchTitle, subtitle: l10n.searchSubtitle, showBack: true),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
            child: AppSearchBar(
              hint: l10n.searchHint,
              controller: _query,
              autofocus: widget.initialType == null,
              focused: true,
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (index) {
                final matches = q.isEmpty
                    ? index
                    : index
                        .where((i) =>
                            normalizeForSearch(i.title).contains(q) ||
                            normalizeForSearch(i.subtitle ?? '').contains(q))
                        .toList();
                int count(SearchItemType? t) =>
                    t == null ? matches.length : matches.where((m) => m.type == t).length;
                final visible = (_type == null ? matches : matches.where((m) => m.type == _type).toList());
                final showResults = q.isNotEmpty || _type != null;
                return ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
                  children: [
                    ChipRow(children: [
                      ChipPill(
                        filled: true,
                        label: l10n.chipWithCount(l10n.filterAll, fmt.n(count(null))),
                        selected: _type == null,
                        onTap: () => setState(() => _type = null),
                      ),
                      for (final t in SearchItemType.values)
                        ChipPill(
                          filled: true,
                          label: l10n.chipWithCount(context.searchTypeLabel(t), fmt.n(count(t))),
                          selected: _type == t,
                          onTap: () => setState(() => _type = t),
                        ),
                    ]),
                    const SizedBox(height: AppSpacing.s12),
                    if (!showResults)
                      EmptyState(
                        compact: true,
                        icon: Icons.manage_search_rounded,
                        title: l10n.searchStartTitle,
                        message: l10n.searchStartMessage,
                      )
                    else if (visible.isEmpty)
                      EmptyState(
                        icon: Icons.search_off_rounded,
                        title: l10n.searchEmptyTitle,
                        message: l10n.searchEmptyMessage,
                      )
                    else
                      for (final item in visible)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                          child: _ResultItem(item: item, onTap: () => context.push(_route(item))),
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

/// ResultItem (SCR_10): title + meta at the start, type badge at the end.
class _ResultItem extends StatelessWidget {
  const _ResultItem({required this.item, required this.onTap});

  final SearchItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fmt = context.fmt;
    final meta = [
      if (item.subtitle != null) item.subtitle!,
      if (item.date != null) fmt.dayMonth(item.date!),
    ].join(' • ');
    return AppCard(
      onTap: onTap,
      radius: AppRadius.md,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: context.text.titleSmall?.copyWith(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(meta, style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Pill(
            label: context.searchTypeLabel(item.type),
            foreground: context.searchTypeColor(item.type),
            background: t.surfaceVariant,
            style: context.text.labelSmall,
          ),
        ],
      ),
    );
  }
}
