import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/post.dart';
import '../providers/app_state.dart';
import '../services/translation_service.dart';
import '../theme/app_theme.dart';
import 'loading_indicator.dart';

/// Judul dan caption post dengan satu tombol Terjemah / Lihat asli.
///
/// Memakai contentId yang sama dengan TranslatableText, sehingga cache
/// terjemahan judul dari Home ikut terpakai.
class TranslatablePost extends StatefulWidget {
  const TranslatablePost({super.key, required this.post});

  final Post post;

  @override
  State<TranslatablePost> createState() => _TranslatablePostState();
}

class _TranslatablePostState extends State<TranslatablePost> {
  late String _target;
  String? _failedTarget;

  String get _titleId => 'post_title_${widget.post.id}';
  String get _captionId => 'post_${widget.post.id}';

  List<String> get _ids =>
      [if (widget.post.title.isNotEmpty) _titleId, _captionId];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Terpanggil lagi saat bahasa di profil diganti.
    _target = Provider.of<AppState>(context).targetLang;
    _loadIfOpen();
  }

  Future<void> _loadIfOpen() async {
    final service = context.read<TranslationService>();
    final post = widget.post;
    final target = _target;
    if (post.lang == target || !_ids.any(service.isOpen)) return;
    // Judul mungkin sudah diterjemahkan di Home: caption ikut dibuka.
    _ids.forEach(service.open);

    Future<TranslationResult> translate(
            String id, String text, Map<String, String>? fallback) =>
        service.translate(
          contentId: id,
          originalText: text,
          sourceLang: post.lang,
          targetLang: target,
          fallbackTranslations: fallback,
        );

    try {
      await Future.wait([
        if (post.title.isNotEmpty)
          translate(_titleId, post.title, post.titleTranslations),
        translate(_captionId, post.caption, post.fallbackTranslations),
      ]);
    } catch (e) {
      debugPrint('Terjemahan gagal: $e');
      _failedTarget = target;
    }
    if (mounted) setState(() {});
  }

  void _show() {
    _ids.forEach(context.read<TranslationService>().open);
    setState(() => _failedTarget = null);
    _loadIfOpen();
  }

  void _hide() {
    _ids.forEach(context.read<TranslationService>().close);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<TranslationService>();
    final post = widget.post;
    final translatable = post.lang != _target;
    final open = translatable && _ids.any(service.isOpen);
    // Ditampilkan bersamaan: menunggu judul dan caption sama-sama siap.
    final ready =
        open && _ids.every((id) => service.cached(id, _target) != null);
    final failed = open && !ready && _failedTarget == _target;

    String textOf(String id, String original) =>
        ready ? service.cached(id, _target)!.text : original;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (post.title.isNotEmpty) ...[
          Text(
            textOf(_titleId, post.title),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(textOf(_captionId, post.caption)),
        if (translatable)
          if (failed) ...[
            Text(
              'Terjemahan gagal.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            _button('Coba lagi', _show),
          ] else if (ready)
            _button('Lihat asli', _hide)
          else if (open)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child:
                  LoadingIndicator(compact: true, label: 'Menerjemahkan…'),
            )
          else
            _button('Terjemah', _show),
      ],
    );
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
