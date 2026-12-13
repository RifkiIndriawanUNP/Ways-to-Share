import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repository.dart';
import '../models/comment.dart';
import '../models/post.dart';
import '../providers/app_state.dart';
import 'translatable_text.dart';
import 'user_avatar.dart';
import 'user_name.dart';

Future<void> showCommentSheet(BuildContext context, Post post) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CommentSheet(post: post),
  );
}

class CommentSheet extends StatelessWidget {
  const CommentSheet({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final comments = repo.postById(post.id)?.comments ?? post.comments;
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.6,
        child: Column(
          children: [
            Text('Komentar', style: Theme.of(context).textTheme.titleMedium),
            Expanded(
              child: comments.isEmpty
                  ? const Center(
                      child: Text('Belum ada komentar. Tulis yang pertama.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: comments.length,
                      itemBuilder: (_, i) => CommentTile(
                        key: ValueKey(comments[i].id),
                        comment: comments[i],
                      ),
                    ),
            ),
            CommentComposer(postId: post.id),
          ],
        ),
      ),
    );
  }
}

class CommentTile extends StatelessWidget {
  const CommentTile({super.key, required this.comment});

  final Comment comment;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserAvatar(userId: comment.authorId, radius: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserName(userId: comment.authorId),
                  TranslatableText(
                    contentId: 'comment_${comment.id}',
                    originalText: comment.text,
                    sourceLang: comment.lang,
                    fallbackTranslations: comment.fallbackTranslations,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class CommentComposer extends StatefulWidget {
  const CommentComposer({super.key, required this.postId, this.focusNode});

  final String postId;
  final FocusNode? focusNode;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    context.read<Repository>().addComment(widget.postId, text, lang: 'auto');
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: widget.focusNode,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(
                  hintText: 'Tulis komentar',
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Kirim',
              icon: const Icon(Icons.send),
              onPressed: _send,
            ),
          ],
        ),
      );
}