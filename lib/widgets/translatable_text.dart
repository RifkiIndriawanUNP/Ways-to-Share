import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/translation_service.dart';
import 'loading_indicator.dart';

const _labels = {
  'id': 'Indonesia',
  'en': 'Inggris',
  'ja': 'Jepang',
  'pt': 'Portugis',
  'de': 'Jerman',
};

/// Teks dengan tombol Terjemah / Lihat asli.
///
/// Isi [sourceLang] dengan 'auto' bila bahasanya tidak diketahui
/// (mis. komentar baru); Gemini yang akan mendeteksi.
class TranslatableText extends StatefulWidget {
  const TranslatableText({
    super.key,
    required this.contentId,
    required this.originalText,
    required this.sourceLang,
    this.fallbackTranslations,
    this.style,
  });

  final String contentId;
  final String originalText;
  final String sourceLang;
  final Map<String, String>? fallbackTranslations;
  final TextStyle? style;

  @override
  State<TranslatableText> createState() => _TranslatableTextState();
}

class _TranslatableTextState extends State<TranslatableText> {
  late String _target;
  String? _failedKey;

  String get _key => '${widget.contentId}|$_target';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Terpanggil lagi saat bahasa di profil diganti.
    _target = Provider.of<AppState>(context).targetLang;
    _loadIfOpen();
  }

  @override
  void didUpdateWidget(TranslatableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentId != widget.contentId) _loadIfOpen();
  }

  Future<void> _loadIfOpen() async {
    final service = context.read<TranslationService>();
    if (!service.isOpen(widget.contentId) ||
        widget.sourceLang == _target ||
        service.cached(widget.contentId, _target) != null) {
      return;
    }

    final key = _key;
    try {
      await service.translate(
        contentId: widget.contentId,
        originalText: widget.originalText,
        sourceLang: widget.sourceLang,
        targetLang: _target,
        fallbackTranslations: widget.fallbackTranslations,
      );
    } catch (e) {
      debugPrint('Terjemahan gagal: $e');
      _failedKey = key;
    }
    if (mounted) setState(() {});
  }

  void _show() {
    context.read<TranslationService>().open(widget.contentId);
    setState(() => _failedKey = null);
    _loadIfOpen();
  }

  void _hide() {
    context.read<TranslationService>().close(widget.contentId);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<TranslationService>();
    final translatable = widget.sourceLang != _target;
    final open = translatable && service.isOpen(widget.contentId);
    final result = open ? service.cached(widget.contentId, _target) : null;
    final failed = open && result == null && _failedKey == _key;
    final loading = open && result == null && !failed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(result?.text ?? widget.originalText, style: widget.style),
        // Sumber sama dengan target: tidak ada tombol sama sekali.
        if (translatable)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LoadingIndicator(
                    compact: true,
                    label: 'Menerjemahkan…',
                  ),
                )
              else if (failed) ...[
                Text(
                  'Terjemahan gagal.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                _button('Coba lagi', _show),
              ] else if (result != null) ...[
                _button('Lihat asli', _hide),
                Text(
                  _caption(result),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else
                _button('Terjemah', _show),
            ],
          ),
      ],
    );
  }

  String _caption(TranslationResult result) {
    if (result.fromFallback) return 'Terjemahan tersimpan';
    final from = _labels[result.detectedLang ?? widget.sourceLang];
    return from == null
        ? 'Diterjemahkan oleh Gemini'
        : 'Diterjemahkan Gemini dari bahasa $from';
  }

  Widget _button(String label, VoidCallback onPressed) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 36),
        ),
        child: Text(label),
      );
}
