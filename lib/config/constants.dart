/// Konstanta global. Cek nama model terbaru di dokumentasi Gemini.
class AppConstants {
  static const String geminiModel = 'gemini-3.5-flash-lite';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  /// ID user aktif (Sari) di users.json.
  static const String activeUserId = 'u1';

  /// kode bahasa -> nama tampilan
  static const Map<String, String> languages = {
    'id': 'Indonesia',
    'en': 'Inggris',
    'ja': 'Jepang',
    'pt': 'Portugis',
    'de': 'Jerman',
  };

  /// Nama bahasa dalam bahasa Inggris, dipakai di prompt Gemini.
  static const Map<String, String> languageNamesEn = {
    'id': 'Indonesian',
    'en': 'English',
    'ja': 'Japanese',
    'pt': 'Portuguese',
    'de': 'German',
  };

  static const String defaultTargetLang = 'id';

  /// Kategori post (tag tetap). Prodi & negara diambil dinamis dari data.
  static const List<String> categories = [
    'Kuesioner',
    'Catatan',
    'Lomba',
    'Cari Tim',
  ];

  static const int maxPostImages = 3;
  static const int maxPdfBytes = 10 * 1024 * 1024;
  static const String shareBaseUrl = 'https://exchangecampus.app';

  static String langName(String code) => languages[code] ?? code;
  static String langNameEn(String code) => languageNamesEn[code] ?? code;
}
