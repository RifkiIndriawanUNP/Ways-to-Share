import 'package:flutter/material.dart';

import '../models/post.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import 'post_card.dart';
import 'translatable_text.dart';

class PostCompactCard extends StatelessWidget {
  const PostCompactCard({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppColors.primarySoft,
      child: Icon(Icons.image_outlined, color: AppColors.primary),
    );
    Widget error(BuildContext _, Object __, StackTrace? ___) => placeholder;
    final thumb = post.imageBytes.isNotEmpty
        ? Image.memory(post.imageBytes.first,
            fit: BoxFit.cover, errorBuilder: error)
        : post.imageAssets.isNotEmpty
            ? Image(
                image: postImage(post.imageAssets.first),
                fit: BoxFit.cover,
                errorBuilder: error)
            : placeholder;

    return Material(
      color: AppColors.surface,
      child: Column(
        children: [
          PostHeader(post: post),
          InkWell(
            onTap: () => AppRoutes.openPost(context, post.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox.square(dimension: 96, child: thumb),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TranslatableText(
                      contentId: post.title.isEmpty
                          ? 'post_${post.id}'
                          : 'post_title_${post.id}',
                      originalText:
                          post.title.isEmpty ? post.caption : post.title,
                      sourceLang: post.lang,
                      fallbackTranslations: post.title.isEmpty
                          ? post.fallbackTranslations
                          : post.titleTranslations,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
          PostActions(post: post),
        ],
      ),
    );
  }
}

/// Memilih bentuk kartu untuk feed dan hasil cari.
Widget postTile(Post p) =>
    (p.category == 'Kuesioner' || p.category == 'Cari Tim') &&
            p.imageAssets.length + p.imageBytes.length <= 1
        ? PostCompactCard(key: ValueKey(p.id), post: p)
        : PostCard(key: ValueKey(p.id), post: p);