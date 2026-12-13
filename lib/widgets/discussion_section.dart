import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/repository.dart';
import '../models/comment.dart';
import '../providers/app_state.dart';
import 'translatable_text.dart';
import 'user_avatar.dart';
import 'user_name.dart';

enum _Sort { best, newest }

/// Bagian diskusi pada detail materi: jumlah, urutan, tulis komentar,
/// vote, balasan, dan "Lihat balasan lainnya".
class DiscussionSection extends StatefulWidget {
  const DiscussionSection({super.key, required this.noteId});

  final String noteId;

  @override
  State<DiscussionSection> createState() => _DiscussionSectionState();
}

class _DiscussionSectionState extends State<DiscussionSection> {
  _Sort _sort = _Sort.best;

  List<Comment> _sorted(List<Comment> list) {
    final copy = [...list];
    if (_sort == _Sort.best) {
      copy.sort((a, b) => b.score.compareTo(a.score));
    } else {
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      copy.sort((a, b) =>
          (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch));
    }
    return copy;
  }

  void _submit(String text, {String? parentId}) {
    context.read<Repository>().addNoteComment(
          widget.noteId,
          text,
          context.read<AppState>().targetLang,
          parentId: parentId,
        );
  }

  @override
  Widget build(BuildContext context) {
    final note = context.watch<Repository>().noteById(widget.noteId);
    if (note == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final threads = _sorted(note.comments);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text('Diskusi ${note.commentCount}',
                    style: theme.textTheme.titleMedium),
              ),
              PopupMenuButton<_Sort>(
                tooltip: 'Urutkan',
                initialValue: _sort,
                onSelected: (v) => setState(() => _sort = v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: _Sort.best, child: Text('Terbaik')),
                  PopupMenuItem(value: _Sort.newest, child: Text('Terbaru')),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.swap_vert, size: 18),
                    const SizedBox(width: 4),
                    Text(_sort == _Sort.best ? 'Terbaik' : 'Terbaru'),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _Composer(
              hint: 'Tulis komentar...',
              onSubmit: (t) => _submit(t),
            ),
            const SizedBox(height: 16),
            if (threads.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('Belum ada diskusi. Jadilah yang pertama!',
                      style: theme.textTheme.bodySmall),
                ),
              )
            else
              for (final c in threads)
                _Thread(
                  key: ValueKey(c.id),
                  noteId: widget.noteId,
                  root: c,
                  onReply: (text) => _submit(text, parentId: c.id),
                ),
          ],
        ),
      ),
    );
  }
}

/// Satu komentar tingkat atas beserta balasannya.
class _Thread extends StatefulWidget {
  const _Thread({
    super.key,
    required this.noteId,
    required this.root,
    required this.onReply,
  });

  final String noteId;
  final Comment root;
  final ValueChanged<String> onReply;

  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> {
  bool _expanded = false;
  bool _replying = false;

  @override
  Widget build(BuildContext context) {
    final root = widget.root;
    final theme = Theme.of(context);
    final replies = root.replies;
    final hiddenCount = replies.length - 1;
    final visible =
        _expanded || replies.length <= 1 ? replies : replies.take(1).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CommentRow(
            noteId: widget.noteId,
            comment: root,
            onReply: () => setState(() => _replying = !_replying),
          ),
          if (replies.isNotEmpty || _replying)
            Container(
              margin: const EdgeInsets.only(left: 15, top: 8),
              padding: const EdgeInsets.only(left: 14),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final r in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CommentRow(
                        noteId: widget.noteId,
                        comment: r,
                        isReply: true,
                        onReply: () => setState(() => _replying = true),
                      ),
                    ),
                  if (replies.length > 1)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => setState(() => _expanded = !_expanded),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                              _expanded
                                  ? Icons.remove_circle_outline
                                  : Icons.add_circle_outline,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _expanded
                                  ? 'Sembunyikan balasan'
                                  : 'Lihat $hiddenCount balasan lainnya',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(color: theme.colorScheme.primary),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  if (_replying)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _Composer(
                        hint: 'Tulis balasan...',
                        autofocus: true,
                        onCancel: () => setState(() => _replying = false),
                        onSubmit: (t) {
                          widget.onReply(t);
                          setState(() {
                            _replying = false;
                            _expanded = true;
                          });
                        },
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

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.noteId,
    required this.comment,
    required this.onReply,
    this.isReply = false,
  });

  final String noteId;
  final Comment comment;
  final VoidCallback onReply;
  final bool isReply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = context.read<Repository>();
    final c = comment;
    final time = _timeAgo(c.createdAt);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UserAvatar(userId: c.authorId, radius: isReply ? 14 : 16),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Flexible(child: UserName(userId: c.authorId)),
                if (time.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text('· $time', style: theme.textTheme.bodySmall),
                ],
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Opsi',
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz, size: 20),
                  onSelected: (_) {
                    Clipboard.setData(ClipboardData(text: c.text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Komentar disalin.')),
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'copy', child: Text('Salin teks')),
                  ],
                ),
              ]),
              const SizedBox(height: 2),
              TranslatableText(
                contentId: 'note_comment_${c.id}',
                originalText: c.text,
                sourceLang: c.lang,
                fallbackTranslations: c.fallbackTranslations,
              ),
              const SizedBox(height: 4),
              Row(children: [
                _VoteButton(
                  icon: Icons.arrow_upward,
                  tooltip: 'Upvote',
                  color: c.myVote == 1 ? theme.colorScheme.primary : null,
                  onTap: () => repo.voteNoteComment(noteId, c.id, 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '${c.score}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: c.myVote == 1
                          ? theme.colorScheme.primary
                          : c.myVote == -1
                              ? theme.colorScheme.error
                              : null,
                    ),
                  ),
                ),
                _VoteButton(
                  icon: Icons.arrow_downward,
                  tooltip: 'Downvote',
                  color: c.myVote == -1 ? theme.colorScheme.error : null,
                  onTap: () => repo.voteNoteComment(noteId, c.id, -1),
                ),
                const SizedBox(width: 12),
                InkWell(
                  onTap: onReply,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.reply, size: 18),
                      const SizedBox(width: 4),
                      Text('Balas', style: theme.textTheme.labelLarge),
                    ]),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

/// Kolom tulis komentar / balasan.
class _Composer extends StatefulWidget {
  const _Composer({
    required this.hint,
    required this.onSubmit,
    this.onCancel,
    this.autofocus = false,
  });

  final String hint;
  final ValueChanged<String> onSubmit;
  final VoidCallback? onCancel;
  final bool autofocus;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text);
    _controller.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: TextField(
          controller: _controller,
          autofocus: widget.autofocus,
          minLines: 1,
          maxLines: 4,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
        ),
      ),
      if (widget.onCancel != null)
        IconButton(
          tooltip: 'Batal',
          icon: const Icon(Icons.close),
          onPressed: widget.onCancel,
        ),
      IconButton(
        tooltip: 'Kirim',
        icon: const Icon(Icons.send),
        onPressed: _send,
      ),
    ]);
  }
}

String _timeAgo(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt';
  if (d.inHours < 24) return '${d.inHours} jam';
  return '${d.inDays} hari';
}
