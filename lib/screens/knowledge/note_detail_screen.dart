import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/note.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/discussion_section.dart';
import '../../widgets/note_card.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

/// Detail arsip: cover, tombol Baca, info materi, dan diskusi.
/// Isi lengkap + fitur AI ada di [NoteReaderScreen].
class NoteDetailScreen extends StatelessWidget {
  const NoteDetailScreen({super.key, required this.noteId});

  final String noteId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final note = repo.noteById(noteId);
    if (note == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Catatan tidak ditemukan.')),
      );
    }
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _CoverHeader(note: note),
              Card(
                margin: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        if (note.course.isNotEmpty)
                          _Pill(
                            label: note.course,
                            background: theme.colorScheme.primaryContainer,
                            foreground: theme.colorScheme.onPrimaryContainer,
                          ),
                        if (note.major.isNotEmpty)
                          _Pill(
                            label: note.major,
                            background: theme.colorScheme.tertiaryContainer,
                            foreground: theme.colorScheme.onTertiaryContainer,
                          ),
                      ]),
                      const SizedBox(height: 12),
                      Text(
                        note.title,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        if (note.ownerId.isNotEmpty) ...[
                          UserAvatar(userId: note.ownerId, radius: 16),
                          const SizedBox(width: 8),
                          Expanded(child: UserName(userId: note.ownerId)),
                        ] else
                          const Spacer(),
                        IconButton(
                          tooltip: note.saved
                              ? 'Hapus dari koleksi'
                              : 'Simpan ke koleksi',
                          icon: Icon(note.saved
                              ? Icons.bookmark
                              : Icons.bookmark_border),
                          onPressed: () => repo.toggleSaveNote(note.id),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              DiscussionSection(noteId: note.id),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoverHeader extends StatelessWidget {
  const _CoverHeader({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 300 + top,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NoteCover(note: note),
          Positioned(
            top: top + 8,
            left: 12,
            child: Material(
              color: Colors.white70,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Kembali',
                icon: const Icon(Icons.chevron_left, color: Colors.black87),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FilledButton.icon(
              onPressed: () => AppRoutes.openNoteReader(context, note.id),
              icon: const Icon(Icons.menu_book),
              label: const Text('Baca'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
