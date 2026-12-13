import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../config/constants.dart';
import 'gemini_service.dart';

class DocumentException implements Exception {
  DocumentException(this.message);
  final String message;

  @override
  String toString() => message;
}

class DocumentService {
  DocumentService(this.gemini);

  final GeminiService gemini;

  Future<String> extractPdfText(Uint8List bytes) async {
    if (bytes.length > AppConstants.maxPdfBytes) {
      throw DocumentException('PDF maksimal 10 MB.');
    }
    try {
      final text = await gemini.generateFromPdf(
        'Extract all readable text from this PDF in its original language. '
        'Do not translate, summarize, or add comments. Return plain text only.',
        bytes,
      );
      if (text.trim().isNotEmpty) return text.trim();
    } on GeminiException catch (e) {
      throw DocumentException('Gagal membaca PDF: ${e.message}');
    }
    throw DocumentException('Tidak ada teks di PDF ini.');
  }

  String extractPptxText(Uint8List bytes) {
    // .ppt lama berformat OLE, bukan ZIP.
    if (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw DocumentException(
          'File bukan .pptx. Format .ppt lama tidak didukung; simpan ulang sebagai .pptx.');
    }
    final slides = <int, String>{};
    try {
      final path = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
      for (final file in ZipDecoder().decodeBytes(bytes)) {
        final match = path.firstMatch(file.name);
        if (match == null) continue;
        final xml = utf8.decode(file.content as List<int>);
        slides[int.parse(match[1]!)] = RegExp(r'<a:p[ >].*?</a:p>', dotAll: true)
            .allMatches(xml)
            .map((p) => RegExp(r'<a:t>(.*?)</a:t>', dotAll: true)
                .allMatches(p[0]!)
                .map((t) => _unescape(t[1]!))
                .join())
            .where((line) => line.trim().isNotEmpty)
            .join('\n');
      }
    } catch (_) {
      throw DocumentException('File PPTX rusak atau tidak bisa dibaca.');
    }
    final text = (slides.keys.toList()..sort())
        .map((n) => slides[n]!)
        .where((t) => t.isNotEmpty)
        .join('\n\n');
    if (text.isEmpty) throw DocumentException('Tidak ada teks di PPTX ini.');
    return text;
  }

  String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
