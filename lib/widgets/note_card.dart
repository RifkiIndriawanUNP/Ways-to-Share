import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../models/note.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';

/// Cover materi yang dibuat otomatis:
/// - PDF: halaman pertama file, selebar area cover, dipotong dari bawah.
/// - Teks, PPT, atau PDF yang belum/tidak bisa dibuka: judul di latar putih.
/// Tidak bisa digulir atau diperbesar, jadi ketukan tetap sampai ke induknya.
class NoteCover extends StatelessWidget {
  const NoteCover({super.key, required this.note});

  final Note note;

  bool get _hasPdf =>
      note.type == NoteType.pdf &&
      (note.fileBytes != null || note.fileAsset.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, size) {
      final width = size.maxWidth;
      final titleCover = _TitleCover(title: note.title, wide: width >= 400);
      if (!_hasPdf) return titleCover;

      // document null = masih dimuat atau gagal dibuka -> cover judul.
      Widget firstPage(BuildContext context, PdfDocument? document) {
        if (document == null || document.pages.isEmpty) return titleCover;
        final page = document.pages.first;
        if (page.width <= 0 || page.height <= 0) return titleCover;
        final pageHeight = width * page.height / page.width;
        return ColoredBox(
          color: AppColors.surface,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minWidth: width,
              maxWidth: width,
              minHeight: 0,
              maxHeight: double.infinity,
              child: SizedBox(
                width: width,
                height: pageHeight,
                child: IgnorePointer(
                  child: PdfPageView(
                    document: document,
                    pageNumber: 1,
                    alignment: Alignment.topCenter,
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return PdfDocumentViewBuilder(
        documentRef: note.fileBytes != null
            ? PdfDocumentRefData(note.fileBytes!, sourceName: note.id)
            : PdfDocumentRefAsset(note.fileAsset),
        builder: firstPage,
      );
    });
  }
}

class _TitleCover extends StatelessWidget {
  const _TitleCover({required this.title, required this.wide});

  final String title;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.divider),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            title,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: wide ? 22 : 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => AppRoutes.openNote(context, note.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: NoteCover(note: note)),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(note.course,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grid 2 kolom (3 bila lebar). [embedded] untuk ditaruh di dalam ListView lain.
class NoteGrid extends StatelessWidget {
  const NoteGrid({super.key, required this.notes, this.embedded = false});

  final List<Note> notes;
  final bool embedded;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, size) => GridView.count(
          shrinkWrap: embedded,
          physics: embedded ? const NeverScrollableScrollPhysics() : null,
          padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md,
              embedded ? AppSpacing.md : AppSpacing.navClearance + 72),
          crossAxisCount: size.maxWidth >= 520 ? 3 : 2,
          childAspectRatio: 0.7,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          children: [for (final n in notes) NoteCard(key: ValueKey(n.id), note: n)],
        ),
      );
}
