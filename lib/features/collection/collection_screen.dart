import 'dart:async';

import '../gameplay/controller/game_assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/tts_service.dart';
import '../../core/dictionary/definition_repository.dart';
import '../../core/storage/storage_models.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../home/progress_notifier.dart';

enum CollectionSort { recent, az, longest, highestScore }

/// Full searchable, sortable, filterable Word Collection screen.
class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  static const int defaultTotalDictionaryWords = 53929;

  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  CollectionSort _sort = CollectionSort.recent;
  int? _lengthFilter; // null = All, 3..7, 8 = 8+

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() => _query = value.trim().toUpperCase());
      }
    });
  }

  List<WordEntry> _filteredAndSorted(Map<String, WordEntry> entriesMap) {
    var list = entriesMap.values.where((e) {
      if (_query.isNotEmpty && !e.word.contains(_query)) return false;
      if (_lengthFilter != null) {
        if (_lengthFilter == 8) {
          if (e.word.length < 8) return false;
        } else if (e.word.length != _lengthFilter) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sort) {
      case CollectionSort.recent:
        list.sort((a, b) => b.firstFoundAt.compareTo(a.firstFoundAt));
      case CollectionSort.az:
        list.sort((a, b) => a.word.compareTo(b.word));
      case CollectionSort.longest:
        list.sort((a, b) {
          final cmp = b.word.length.compareTo(a.word.length);
          return cmp != 0 ? cmp : a.word.compareTo(b.word);
        });
      case CollectionSort.highestScore:
        list.sort((a, b) {
          final cmp = b.bestScore.compareTo(a.bestScore);
          return cmp != 0 ? cmp : a.word.compareTo(b.word);
        });
    }
    return list;
  }

  void _showWordDetails(WordEntry entry, WordDefinition def) {
    final c = context.twistColors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        entry.word,
                        style: AppTextStyles.headlineMd.copyWith(
                          color: c.onCard,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: AppRadius.fullAll,
                        ),
                        child: Text(
                          def.pos,
                          style: AppTextStyles.labelSm.copyWith(
                            color: c.muted,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Listen',
                  onPressed: () {
                    ref
                        .read(ttsServiceProvider)
                        .speakWordAndMeaning(
                          entry.word,
                          meaning: def.meaning,
                          force: true,
                        );
                  },
                  icon: Icon(Icons.volume_up_rounded, color: c.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              def.meaning,
              style: AppTextStyles.bodyMd.copyWith(color: c.onCard),
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _DetailStat(label: 'BEST SCORE', value: '${entry.bestScore}'),
                _DetailStat(
                  label: 'TIMES FOUND',
                  value: '${entry.timesFound}×',
                ),
                _DetailStat(
                  label: 'DISCOVERED',
                  value: 'Level ${entry.levelId}',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final progress = ref.watch(progressNotifierProvider);
    final defRepo = ref.watch(definitionRepositoryProvider);
    final totalDictionaryWords =
        ref.watch(gameAssetsProvider)?.dictionary.wordCount ??
        defaultTotalDictionaryWords;
    final allEntries = progress.wordEntries;
    final filtered = _filteredAndSorted(allEntries);

    var longestWord = '—';
    WordEntry? bestEntry;
    for (final e in allEntries.values) {
      if (longestWord == '—' || e.word.length > longestWord.length) {
        longestWord = e.word;
      }
      if (bestEntry == null || e.bestScore > bestEntry.bestScore) {
        bestEntry = e;
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Word Collection',
              subtitle: 'Your discovered words',
              onBack: () => context.go(AppRoutes.home),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Column(
                children: [
                  GameCard(
                    backgroundColor: c.surface,
                    padding: const EdgeInsets.all(AppSpacing.sm + 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${allEntries.length} of $totalDictionaryWords words discovered',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelSm.copyWith(
                                  color: c.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '${(allEntries.length / totalDictionaryWords * 100).toStringAsFixed(1)}%',
                              style: AppTextStyles.labelSm.copyWith(
                                color: c.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        GameProgressBar(
                          value: allEntries.length / totalDictionaryWords,
                          height: 6,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Longest: $longestWord',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelSm.copyWith(
                                  color: c.muted,
                                ),
                              ),
                            ),
                            Text(
                              bestEntry != null && bestEntry.bestScore > 0
                                  ? 'Best: ${bestEntry.word} (${bestEntry.bestScore})'
                                  : 'Best: —',
                              style: AppTextStyles.labelSm.copyWith(
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search discovered words…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      isDense: true,
                      filled: true,
                      fillColor: c.card,
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.lgAll,
                        borderSide: BorderSide(color: c.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.lgAll,
                        borderSide: BorderSide(color: c.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterChip(
                          label: 'Recent',
                          selected: _sort == CollectionSort.recent,
                          onTap: () =>
                              setState(() => _sort = CollectionSort.recent),
                        ),
                        _FilterChip(
                          label: 'A–Z',
                          selected: _sort == CollectionSort.az,
                          onTap: () =>
                              setState(() => _sort = CollectionSort.az),
                        ),
                        _FilterChip(
                          label: 'Longest',
                          selected: _sort == CollectionSort.longest,
                          onTap: () =>
                              setState(() => _sort = CollectionSort.longest),
                        ),
                        _FilterChip(
                          label: 'Top Score',
                          selected: _sort == CollectionSort.highestScore,
                          onTap: () => setState(
                            () => _sort = CollectionSort.highestScore,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final len in [null, 3, 4, 5, 6, 7, 8])
                          _FilterChip(
                            label: len == null
                                ? 'All'
                                : (len == 8 ? '8+' : '$len'),
                            selected: _lengthFilter == len,
                            onTap: () => setState(() => _lengthFilter = len),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          allEntries.isEmpty
                              ? 'Play levels and submit words to build your Word Collection.'
                              : 'No discovered words match your filter.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final def = defRepo.lookup(entry.word);
                        return GameCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          onTap: def == null
                              ? null
                              : () => _showWordDetails(entry, def),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          entry.word,
                                          style: AppTextStyles.bodyMd.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: c.onCard,
                                          ),
                                        ),
                                        if (def != null) ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            def.pos,
                                            style: AppTextStyles.labelSm
                                                .copyWith(
                                                  color: c.muted,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                          ),
                                        ],
                                        if (entry.bestScore > 0) ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            '+${entry.bestScore}',
                                            style: AppTextStyles.labelSm
                                                .copyWith(
                                                  color: c.success,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (def != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        def.meaning,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.labelSm.copyWith(
                                          color: c.muted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Speak word',
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  ref
                                      .read(ttsServiceProvider)
                                      .speakWordAndMeaning(
                                        entry.word,
                                        meaning: def?.meaning,
                                        force: true,
                                      );
                                },
                                icon: Icon(
                                  Icons.volume_up_rounded,
                                  size: 20,
                                  color: c.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.fullAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? c.primary : c.surface,
            borderRadius: AppRadius.fullAll,
            border: Border.all(color: selected ? c.primary : c.border),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelSm.copyWith(
              color: selected ? c.onPrimary : c.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSm.copyWith(color: c.muted, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.bodyMd.copyWith(
            fontWeight: FontWeight.w800,
            color: c.onCard,
          ),
        ),
      ],
    );
  }
}
