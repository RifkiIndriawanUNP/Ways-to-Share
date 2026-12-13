import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../data/repository.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'tag_chip.dart';

Future<void> showFilterSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FilterSheet(),
    );

class FilterSheet extends StatelessWidget {
  const FilterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final repo = context.read<Repository>();

    List<Widget> group(String title, Iterable<String> values,
            Set<String> selected, void Function(String) toggle) =>
        [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
            for (final v in values)
              TagChip(
                label: v,
                selected: selected.contains(v),
                onTap: () => toggle(v),
              ),
          ]),
          const SizedBox(height: AppSpacing.lg),
        ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...group('Kategori', AppConstants.categories,
              state.selectedCategories, state.toggleCategory),
          ...group('Prodi', repo.postMajors, state.selectedMajors,
              state.toggleMajor),
          ...group('Negara', repo.postCountries, state.selectedCountries,
              state.toggleCountry),
          TextButton(
              onPressed: state.clearFilters, child: const Text('Hapus filter')),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Terapkan')),
        ],
      ),
    );
  }
}
