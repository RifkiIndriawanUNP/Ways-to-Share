import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/note.dart';
import '../../providers/app_state.dart';
import '../../services/ai_features.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/translatable_text.dart';

/// Hasil AI yang disimpan selama halaman baca terbuka, supaya membuka
/// overlay berulang kali tidak memanggil AI lagi.
class _AiCache {
  NoteSummary? summary;
  String? summaryLang;
  String? explanation;
  String? explanationLang;
}

/// Halaman isi penuh materi. Tombol Ringkas melayang di pojok; saat ditekan,
/// ringkasan muncul sebagai overlay yang bisa disalin.
class NoteReaderScreen extends StatefulWidget {
  const NoteReaderScreen({super.key, required this.noteId});

  final String noteId;

  @override
  State<NoteReaderScreen> createState() => _NoteReaderScreenState();
}

class _NoteReaderScreenState extends State<NoteReaderScreen> {
  final _cache = _AiCache();
  bool _pdfMode = true;

  void _openAiSheet(Note note, String major, String lang) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (_, scrollController) => _AiSheet(
          content: note.content,
          major: major,
          lang: lang,
          cache: _cache,
          scrollController: scrollController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final repo = context.watch<Repository>();
    final note = repo.noteById(widget.noteId);
    if (note == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Catatan tidak ditemukan.')),
      );
    }
    final theme = Theme.of(context);
    final hasPdf = note.type == NoteType.pdf &&
        (note.fileBytes != null || note.fileAsset.isNotEmpty);
    final showPdf = hasPdf && _pdfMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (hasPdf)
            IconButton(
              tooltip: showPdf ? 'Teks dan terjemahan' : 'Lihat PDF',
              icon: Icon(showPdf ? Icons.translate : Icons.picture_as_pdf),
              onPressed: () => setState(() => _pdfMode = !_pdfMode),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'summarize_note',
        tooltip: 'Ringkas materi',
        onPressed: () =>
            _openAiSheet(note, repo.currentUser.major, state.targetLang),
        icon: const Icon(Icons.short_text),
        label: const Text('Ringkas'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: showPdf
              ? (note.fileBytes != null
                  ? PdfViewer.data(note.fileBytes!, sourceName: note.id)
                  : PdfViewer.asset(note.fileAsset))
              : ListView(
                  // Ruang bawah agar teks terakhir tidak tertutup tombol.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    Text(note.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text('${note.major}, ${note.campus}, ${note.country}',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 16),
                    TranslatableText(
                      contentId: 'note_${note.id}',
                      originalText: note.content,
                      sourceLang: note.lang,
                      fallbackTranslations: note.fallbackTranslations,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Isi overlay: ringkasan (otomatis dibuat saat dibuka) dan penjelasan
/// sesuai prodi (dibuat saat tombolnya ditekan). Keduanya bisa disalin.
class _AiSheet extends StatefulWidget {
  const _AiSheet({
    required this.content,
    required this.major,
    required this.lang,
    required this.cache,
    required this.scrollController,
  });

  final String content;
  final String major;
  final String lang;
  final _AiCache cache;
  final ScrollController scrollController;

  @override
  State<_AiSheet> createState() => _AiSheetState();
}

class _AiSheetState extends State<_AiSheet> {
  bool _loadingSummary = false;
  bool _loadingExplanation = false;
  bool _summaryFailed = false;
  bool _explanationFailed = false;
  String? _copiedKey;
  Timer? _copyTimer;

  _AiCache get _cache => widget.cache;

  bool get _hasSummary =>
      _cache.summary != null && _cache.summaryLang == widget.lang;
  bool get _hasExplanation =>
      _cache.explanation != null && _cache.explanationLang == widget.lang;

  @override
  void initState() {
    super.initState();
    if (!_hasSummary) _summarize();
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _summarize() async {
    setState(() {
      _loadingSummary = true;
      _summaryFailed = false;
    });
    try {
      final result = await context
          .read<AiFeatures>()
          .summarize(content: widget.content, targetLang: widget.lang);
      _cache
        ..summary = result
        ..summaryLang = widget.lang;
    } catch (_) {
      if (mounted) _summaryFailed = true;
    } finally {
      if (mounted) setState(() => _loadingSummary = false);
    }
  }

  Future<void> _explain() async {
    setState(() {
      _loadingExplanation = true;
      _explanationFailed = false;
    });
    try {
      final result = await context.read<AiFeatures>().explainForMajor(
            content: widget.content,
            major: widget.major,
            targetLang: widget.lang,
          );
      _cache
        ..explanation = result
        ..explanationLang = widget.lang;
    } catch (_) {
      if (mounted) _explanationFailed = true;
    } finally {
      if (mounted) setState(() => _loadingExplanation = false);
    }
  }

  Future<void> _copy(String key, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copiedKey = key);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedKey = null);
    });
  }

  String _formatSummary(NoteSummary s) {
    final buf = StringBuffer();
    for (final p in s.points) {
      buf.writeln('• $p');
    }
    if (s.keyTerms.isNotEmpty) {
      buf.writeln('\nIstilah kunci:');
      for (final t in s.keyTerms) {
        buf.writeln('• ${t.term}: ${t.meaning}');
      }
    }
    return buf.toString().trimRight();
  }

  Widget _error(String message, VoidCallback onRetry) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text('Ringkasan materi', style: theme.textTheme.titleLarge),
        if (_loadingSummary) const LoadingIndicator(),
        if (_summaryFailed && !_loadingSummary)
          _error('Ringkasan gagal dibuat.', _summarize),
        if (_hasSummary && !_loadingSummary)
          _ResultCard(
            title: 'Ringkasan',
            body: _formatSummary(_cache.summary!),
            copied: _copiedKey == 'summary',
            onCopy: () => _copy('summary', _formatSummary(_cache.summary!)),
          ),
        const SizedBox(height: 20),
        FilledButton.tonalIcon(
          onPressed: _loadingExplanation ? null : _explain,
          icon: const Icon(Icons.lightbulb_outline),
          label: const Text('Jelaskan untuk prodiku'),
        ),
        if (_loadingExplanation) const LoadingIndicator(),
        if (_explanationFailed && !_loadingExplanation)
          _error('Penjelasan gagal dibuat.', _explain),
        if (_hasExplanation && !_loadingExplanation)
          _ResultCard(
            title: 'Untuk mahasiswa ${widget.major}',
            body: _cache.explanation!,
            copied: _copiedKey == 'explanation',
            onCopy: () => _copy('explanation', _cache.explanation!),
          ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.title,
    required this.body,
    required this.copied,
    required this.onCopy,
  });

  final String title;
  final String body;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              TextButton.icon(
                onPressed: onCopy,
                icon: Icon(copied ? Icons.check : Icons.copy, size: 18),
                label: Text(copied ? 'Tersalin' : 'Salin'),
              ),
            ]),
            const SizedBox(height: 8),
            SelectableText(body),
          ],
        ),
      ),
    );
  }
}
