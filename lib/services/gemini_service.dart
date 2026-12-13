import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class GeminiException implements Exception {
  GeminiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'GeminiException($statusCode): $message';
}

/// Klien tipis untuk Gemini REST API (generateContent).
class GeminiService {
  GeminiService({
    required this.apiKey,
    this.model = 'gemini-3.5-flash-lite',
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
    this.retryDelay = const Duration(milliseconds: 1500),
  }) : _client = client ?? http.Client();

  final String apiKey;
  final String model;
  final Duration timeout;
  final Duration retryDelay;
  final http.Client _client;

  /// Jawaban berupa teks biasa.
  Future<String> generate(String prompt, {String? system}) =>
      _send(prompt, system: system);

  /// Prompt dengan lampiran PDF (inline_data). Batas waktu lebih panjang.
  Future<String> generateFromPdf(String prompt, Uint8List bytes) => _send(
        prompt,
        pdf: bytes,
        limit: const Duration(seconds: 90),
      );

  /// Jawaban berupa objek JSON sesuai [schema].
  Future<Map<String, dynamic>> generateJson(
    String prompt, {
    required Map<String, dynamic> schema,
    String? system,
  }) async {
    final text = await _send(prompt, system: system, schema: schema);
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Ditangani di bawah.
    }
    throw GeminiException('Respons bukan objek JSON yang valid');
  }

  Future<String> _send(
    String prompt, {
    String? system,
    Map<String, dynamic>? schema,
    Uint8List? pdf,
    Duration? limit,
  }) async {
    if (apiKey.isEmpty) {
      throw GeminiException('API key kosong. Isi lib/config/secrets.dart');
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );
    final body = jsonEncode({
      if (system != null)
        'systemInstruction': {
          'parts': [
            {'text': system}
          ]
        },
      'contents': [
        {
          'role': 'user',
          'parts': [
            if (pdf != null)
              {
                'inline_data': {
                  'mime_type': 'application/pdf',
                  'data': base64Encode(pdf),
                }
              },
            {'text': prompt}
          ]
        }
      ],
      if (schema != null)
        'generationConfig': {
          'responseMimeType': 'application/json',
          'responseSchema': schema,
        },
    });

    var response = await _post(uri, body, limit);
    // Sekali coba ulang untuk rate limit atau gangguan sementara.
    if (const {429, 500, 503}.contains(response.statusCode)) {
      await Future<void>.delayed(retryDelay);
      response = await _post(uri, body, limit);
    }

    // bodyBytes + utf8 agar huruf Jepang, Portugis, dll. tidak rusak.
    final raw = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode != 200) {
      throw GeminiException(raw, statusCode: response.statusCode);
    }
    return _extractText(raw);
  }

  Future<http.Response> _post(Uri uri, String body, Duration? limit) async {
    try {
      return await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(limit ?? timeout);
    } on TimeoutException {
      throw GeminiException('Waktu permintaan habis');
    } on http.ClientException catch (e) {
      throw GeminiException('Gagal terhubung: ${e.message}');
    }
  }

  String _extractText(String raw) {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final parts = data['candidates'][0]['content']['parts'] as List;
      final text = parts
          .where((p) => p['thought'] != true)
          .map((p) => (p['text'] ?? '') as String)
          .join()
          .trim();
      if (text.isNotEmpty) return text;
    } catch (_) {
      // Struktur tidak sesuai, misalnya jawaban diblokir.
    }
    throw GeminiException('Gemini tidak mengembalikan teks', statusCode: 200);
  }
}
