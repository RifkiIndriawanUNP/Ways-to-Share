import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../data/repository.dart';
import '../../navigation/app_routes.dart';
import '../../navigation/nav_collapse.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/post_compact_card.dart';
import '../../widgets/tag_chip.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final repo = context.read<Repository>();
    final before = repo.posts.length;
    await AppRoutes.openCreatePost(context);
    if (!mounted || repo.posts.length == before) return;
    context.read<AppState>().clearFilters(); // agar post baru terlihat
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final posts = state.applyFilter(context.watch<Repository>().posts);

    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: TagChip(label: label, selected: selected, onTap: onTap),
        );

    return Scaffold(
      floatingActionButton: NavFabPadding(
        child: FloatingActionButton(
          tooltip: 'Buat post',
          onPressed: _create,
          child: const Icon(Icons.add),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                floating: true, // muncul lagi begitu digeser ke atas
                snap: true,
                backgroundColor: AppColors.background,
                title: const Text('World to Share'),
                actions: [
                  Container(
                    margin: const EdgeInsets.only(right: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: AppShadows.soft,
                    ),
                    child: Row(children: [
                      IconButton(
                        tooltip: 'Cari',
                        icon: const Icon(Icons.search),
                        onPressed: () => AppRoutes.openSearch(context),
                      ),
                      IconButton(
                        tooltip: 'Filter',
                        icon: const Icon(Icons.filter_alt_outlined),
                        onPressed: () => showFilterSheet(context),
                      ),
                    ]),
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(64),
                  child: SizedBox(
                    height: 64,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: PointerDeviceKind.values.toSet()),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          chip('Semua', !state.hasFilter, state.clearFilters),
                          for (final c in AppConstants.categories)
                            chip(c, state.selectedCategories.contains(c),
                                () => state.toggleCategory(c)),
                          chip('+', false, () => showFilterSheet(context)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (posts.isEmpty)
                SliverFillRemaining(
                  child: EmptyState(
                    message: 'Tidak ada postingan untuk filter ini.',
                    actionLabel: 'Hapus filter',
                    onAction: state.clearFilters,
                  ),
                )
              else
                SliverPadding(
                  padding:
                      const EdgeInsets.only(bottom: AppSpacing.navClearance),
                  sliver: SliverList.separated(
                    itemCount: posts.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) => postTile(posts[i]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}