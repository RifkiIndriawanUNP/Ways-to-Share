import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/constants.dart';
import '../data/repository.dart';
import '../models/post.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import 'comment_sheet.dart';
import 'tag_chip.dart';
import 'translatable_post.dart';
import 'translatable_text.dart';
import 'user_avatar.dart';
import 'user_name.dart';
import 'vote_bar.dart';

/// Sumber gambar post: URL internet atau aset lokal.
ImageProvider postImage(String path) => path.startsWith('http')
    ? NetworkImage(path) as ImageProvider
    : AssetImage(path);

class PostCard extends StatelessWidget {
  const PostCard(
      {super.key, required this.post, this.detail = false, this.onComment});

  final Post post;
  // Di feed hanya judul; caption tampil di layar detail.
  final bool detail;
  final VoidCallback? onComment; // null: buka bottom sheet komentar

  @override
  Widget build(BuildContext context) {
    void open() => AppRoutes.openPost(context, post.id);
    return Material(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PostHeader(post: post),
          if (detail)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
              child: SizedBox(
                width: double.infinity,
                child: TranslatablePost(post: post),
              ),
            ),
          if (!detail && post.title.isNotEmpty)
            PostTitle(post: post, onTap: open),
          // Post tanpa judul menampilkan caption di feed.
          if (!detail && post.title.isEmpty)
            InkWell(
              onTap: open,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                child: SizedBox(
                  width: double.infinity,
                  child: TranslatableText(
                    contentId: 'post_${post.id}',
                    originalText: post.caption,
                    sourceLang: post.lang,
                    fallbackTranslations: post.fallbackTranslations,
                  ),
                ),
              ),
            ),
          if (post.imageBytes.isNotEmpty || post.imageAssets.isNotEmpty)
            GestureDetector(
              onTap: detail ? null : open,
              child: _Images(post: post),
            ),
          PostActions(post: post, onComment: onComment),
        ],
      ),
    );
  }
}

class PostHeader extends StatelessWidget {
  const PostHeader({super.key, required this.post});

  final Post post;

  Future<void> _menu(BuildContext context, String value) async {
    if (value == 'profile') {
      AppRoutes.openProfile(context, post.authorId);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
        ClipboardData(text: '${AppConstants.shareBaseUrl}/post/${post.id}'));
    messenger.showSnackBar(const SnackBar(content: Text('Tautan disalin')));
  }

  /// Pill tag yang bisa ditekan: membuka pencarian dengan tag itu sebagai filter.
  Widget _tappableTag(String label, VoidCallback onTap, {Color? color}) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: 'Cari postingan dengan tag $label',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: TagChip(label: label, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.sm),
        child: Row(
          children: [
            UserAvatar(userId: post.authorId),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: UserName(userId: post.authorId)),
                    Text(' · ${post.timeLabel}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                    _tappableTag(
                      post.category,
                      () => AppRoutes.openSearch(context,
                          category: post.category),
                    ),
                    _tappableTag(
                      post.majorTag,
                      () => AppRoutes.openSearch(context, major: post.majorTag),
                      color: AppColors.accent,
                    ),
                  ]),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz),
              onSelected: (v) => _menu(context, v),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'share', child: Text('Bagikan')),
                PopupMenuItem(value: 'profile', child: Text('Lihat profil')),
              ],
            ),
          ],
        ),
      );
}

class PostTitle extends StatelessWidget {
  const PostTitle({super.key, required this.post, this.onTap});

  final Post post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
          child: SizedBox(
            width: double.infinity,
            child: TranslatableText(
              contentId: 'post_title_${post.id}',
              originalText: post.title,
              sourceLang: post.lang,
              fallbackTranslations: post.titleTranslations,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
}

class PostActions extends StatelessWidget {
  const PostActions({super.key, required this.post, this.onComment});

  final Post post;
  final VoidCallback? onComment;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<Repository>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          VoteBar(
            score: post.score,
            userVote: post.userVote,
            onVote: (v) => repo.vote(post.id, v),
          ),
          TextButton.icon(
            onPressed: onComment ?? () => showCommentSheet(context, post),
            icon: const Icon(Icons.mode_comment_outlined),
            label: Text('${post.comments.length}'),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Simpan',
            icon: Icon(post.saved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () => repo.toggleSavePost(post.id),
          ),
        ],
      ),
    );
  }
}

class _Images extends StatefulWidget {
  const _Images({required this.post});

  final Post post;

  @override
  State<_Images> createState() => _ImagesState();
}

class _ImagesState extends State<_Images> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final List<ImageProvider> images = post.imageBytes.isNotEmpty
        ? [for (final b in post.imageBytes) MemoryImage(b)]
        : [for (final a in post.imageAssets) postImage(a)];
    final dark = AppColors.textPrimary.withValues(alpha: 0.6);

    return AspectRatio(
      aspectRatio: 1.1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            ScrollConfiguration(
              // Agar bisa digeser dengan mouse di Web.
              behavior: ScrollConfiguration.of(context)
                  .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
              child: PageView(
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final image in images)
                    Image(
                      image: image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Center(child: Icon(Icons.image_outlined)),
                    ),
                ],
              ),
            ),
            if (images.length > 1) ...[
              Positioned(
                top: AppSpacing.md,
                right: AppSpacing.md,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: dark,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text('${_page + 1}/${images.length}',
                      style: const TextStyle(
                          color: AppColors.onPrimary, fontSize: 12)),
                ),
              ),
              Positioned(
                bottom: AppSpacing.md,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < images.length; i++)
                      Container(
                        width: i == _page ? 20 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i == _page ? AppColors.surface : dark,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
