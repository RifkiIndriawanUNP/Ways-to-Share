import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/post_card.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentFocus = FocusNode();

  @override
  void dispose() {
    _commentFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = context.watch<Repository>().postById(widget.postId);
    return Scaffold(
      appBar: AppBar(title: const Text('Detail post')),
      body: post == null
          ? const EmptyState(message: 'Postingan tidak ditemukan.')
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: AppSpacing.maxWidth),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          children: [
                            PostCard(
                              post: post,
                              detail: true,
                              onComment: _commentFocus.requestFocus,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Material(
                              color: AppColors.surface,
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text('Komentar',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    const SizedBox(height: AppSpacing.md),
                                    if (post.comments.isEmpty)
                                      const Text(
                                          'Belum ada komentar. Tulis yang pertama.'),
                                    for (final c in post.comments)
                                      CommentTile(
                                          key: ValueKey(c.id), comment: c),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: AppColors.surface,
                        child: CommentComposer(
                          postId: post.id,
                          focusNode: _commentFocus,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}