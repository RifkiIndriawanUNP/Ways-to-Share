import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/note.dart';
import '../../navigation/app_routes.dart';
import '../../navigation/nav_collapse.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/note_card.dart';
import '../../widgets/tag_chip.dart';

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  static const _filters = {
    'Semua': null,
    'PDF': NoteType.pdf,
    'PPT': NoteType.ppt,
    'Teks': NoteType.text,
  };
  NoteType? _type;

  @override
  Widget build(BuildContext context) {
    final notes = context
        .watch<Repository>()
        .notes
        .where((n) => _type == null || n.type == _type)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Archive')),
      floatingActionButton: NavFabPadding(
        child: FloatingActionButton(
          heroTag: 'upload_note',
          tooltip: 'Unggah materi',
          onPressed: () => AppRoutes.openUploadNote(context),
          child: const Icon(Icons.upload_file),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(children: [
                  for (final f in _filters.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: TagChip(
                        label: f.key,
                        selected: _type == f.value,
                        onTap: () => setState(() => _type = f.value),
                      ),
                    ),
                ]),
              ),
              Expanded(
                child: notes.isEmpty
                    ? const EmptyState(message: 'Belum ada materi jenis ini.')
                    : NoteGrid(notes: notes),
              ),
            ],
          ),
        ),
      ),
    );
  }
}