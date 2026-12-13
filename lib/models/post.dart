import 'dart:typed_data';

import 'comment.dart';

class Post {
  final String id;
  final String authorId;
  final String title;
  final Map<String, String> titleTranslations;
  final String caption;
  final List<String> imageAssets; // gambar dari aset
  final List<Uint8List> imageBytes; // gambar unggahan (di memori)
  final String category; // Kuesioner | Catatan | Lomba | Cari Tim
  final String majorTag;
  final String countryTag;
  final String lang;
  final String timeLabel; // mis. "2 jam lalu"
  final Map<String, String> fallbackTranslations;

  int score;
  int userVote; // -1, 0, 1
  bool saved;
  final List<Comment> comments;

  Post({
    required this.id,
    required this.authorId,
    this.title = '',
    this.titleTranslations = const {},
    required this.caption,
    this.imageAssets = const [],
    this.imageBytes = const [],
    required this.category,
    required this.majorTag,
    required this.countryTag,
    required this.lang,
    required this.timeLabel,
    required this.score,
    this.userVote = 0,
    this.saved = false,
    List<Comment>? comments,
    this.fallbackTranslations = const {},
  }) : comments = comments ?? [];

  factory Post.fromJson(Map<String, dynamic> j) {
    // 'imageAsset' (format lama) masih diterima.
    final single = (j['imageAsset'] ?? '') as String;
    return Post(
      id: j['id'] as String,
      authorId: j['authorId'] as String,
      title: (j['title'] ?? '') as String,
      titleTranslations: Map<String, String>.from(
          (j['titleTranslations'] ?? const {}) as Map),
      caption: j['caption'] as String,
      imageAssets: j['imageAssets'] != null
          ? List<String>.from(j['imageAssets'] as List)
          : [if (single.isNotEmpty) single],
      category: (j['category'] ?? '') as String,
      majorTag: (j['majorTag'] ?? '') as String,
      countryTag: (j['countryTag'] ?? '') as String,
      lang: (j['lang'] ?? 'id') as String,
      timeLabel: (j['timeLabel'] ?? '') as String,
      score: (j['score'] ?? 0) as int,
      saved: (j['saved'] ?? false) as bool,
      comments: ((j['comments'] ?? const []) as List)
          .map((c) => Comment.fromJson(c as Map<String, dynamic>))
          .toList(),
      fallbackTranslations: Map<String, String>.from(
          (j['fallbackTranslations'] ?? const {}) as Map),
    );
  }
}
