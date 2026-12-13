import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../data/repository.dart';
import '../../models/post.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/post_compact_card.dart';
import '../../widgets/tag_chip.dart';

/// Pencarian dengan filter sendiri (tidak mengubah filter feed Home).
/// Bisa dibuka dengan filter awal, mis. dari menekan tag di kartu post.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialCategory,
    this.initialMajor,
    this.initialCountry,
  });

  final String? initialCategory;
  final String? initialMajor;
  final String? initialCountry;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  late final Set<String> _categories = {
    if (widget.initialCategory case final c? when c.isNotEmpty) c,
  };
  late final Set<String> _majors = {
    if (widget.initialMajor case final m? when m.isNotEmpty) m,
  };
  late final Set<String> _countries = {
    if (widget.initialCountry case final c? when c.isNotEmpty) c,
  };

  bool get _hasFilter =>
      _categories.isNotEmpty || _majors.isNotEmpty || _countries.isNotEmpty;

  void _toggle(Set<String> set, String v) =>
      setState(() => set.remove(v) || set.add(v));

  void _clearFilters() => setState(() {
        _categories.clear();
        _majors.clear();
        _countries.clear();
      });

  /// Dalam satu grup = OR, antar grup = AND.
  bool _matchesFilter(Post p) =>
      (_categories.isEmpty || _categories.contains(p.category)) &&
      (_majors.isEmpty || _majors.contains(p.majorTag)) &&
      (_countries.isEmpty || _countries.contains(p.countryTag));

  bool _matchesQuery(Repository repo, Post p, String q) =>
      q.isEmpty ||
      [
        p.title,
        ...p.titleTranslations.values,
        p.caption,
        ...p.fallbackTranslations.values,
        repo.userName(p.authorId),
      ].any((s) => s.toLowerCase().contains(q));

  void _openFilterSheet() {
    final repo = context.read<Repository>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          void toggle(Set<String> set, String v) {
            _toggle(set, v);
            setSheet(() {});
          }

          List<Widget> group(
                  String title, Iterable<String> values, Set<String> sel) =>
              [
                Text(title, style: Theme.of(sheetContext).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final v in values)
                      TagChip(
                        label: v,
                        selected: sel.contains(v),
                        onTap: () => toggle(sel, v),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...group('Kategori', AppConstants.categories, _categories),
                ...group('Prodi', repo.postMajors, _majors),
                ...group('Negara', repo.postCountries, _countries),
                TextButton(
                  onPressed: () {
                    _clearFilters();
                    setSheet(() {});
                  },
                  child: const Text('Hapus filter'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text('Terapkan'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _activeFilters() {
    final all = [
      for (final v in _categories) (v, _categories),
      for (final v in _majors) (v, _majors),
      for (final v in _countries) (v, _countries),
    ];
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (label, set) in all)
              TagChip(
                label: '$label  ✕',
                selected: true,
                onTap: () => _toggle(set, label),
              ),
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Hapus semua'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final q = _query.trim().toLowerCase();
    final active = q.isNotEmpty || _hasFilter;
    final results = active
        ? repo.posts
            .where((p) => _matchesFilter(p) && _matchesQuery(repo, p, q))
            .toList()
        : const <Post>[];

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: !_hasFilter,
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
              hintText: 'Cari judul, isi, atau nama', isDense: true),
        ),
        actions: [
          IconButton(
            tooltip: 'Filter',
            onPressed: _openFilterSheet,
            icon: Badge(
              isLabelVisible: _hasFilter,
              smallSize: 8,
              child: const Icon(Icons.filter_alt_outlined),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Column(
            children: [
              if (_hasFilter) _activeFilters(),
              Expanded(
                child: results.isEmpty
                    ? EmptyState(
                        message: active
                            ? 'Tidak ada hasil.'
                            : 'Ketik atau pilih filter untuk mencari postingan.',
                        actionLabel: active && _hasFilter ? 'Hapus filter' : null,
                        onAction: _clearFilters,
                      )
                    : ListView.separated(
                        itemCount: results.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, i) => postTile(results[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
