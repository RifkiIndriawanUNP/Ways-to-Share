import 'dart:typed_data';

import 'comment.dart';

enum NoteType { text, pdf, ppt }

class Note {
  final String id;
  final String ownerId;
  final NoteType type;
  final String title;
  final String course;
  final String major;
  final String campus;
  final String country;
  final String lang;
  final String content; // teks materi, dipakai semua fitur AI
  final String coverAsset;
  final Uint8List? coverBytes;
  final String fileAsset;
  final Uint8List? fileBytes;
  final Map<String, String> fallbackTranslations;
  bool saved;

  /// Komentar tingkat atas; balasan ada di dalam [Comment.replies].
  List<Comment> comments;

  Note({
    required this.id,
    this.ownerId = '',
    this.type = NoteType.text,
    required this.title,
    required this.course,
    required this.major,
    required this.campus,
    required this.country,
    required this.lang,
    required this.content,
    this.coverAsset = '',
    this.coverBytes,
    this.fileAsset = '',
    this.fileBytes,
    this.fallbackTranslations = const {},
    this.saved = false,
    this.comments = const [],
  });

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        ownerId: (j['ownerId'] ?? '') as String,
        type: NoteType.values.asNameMap()[j['type']] ?? NoteType.text,
        title: j['title'] as String,
        course: (j['course'] ?? '') as String,
        major: (j['major'] ?? '') as String,
        campus: (j['campus'] ?? '') as String,
        country: (j['country'] ?? '') as String,
        lang: (j['lang'] ?? 'en') as String,
        content: j['content'] as String,
        coverAsset: (j['coverAsset'] ?? '') as String,
        fileAsset: (j['fileAsset'] ?? '') as String,
        fallbackTranslations: Map<String, String>.from(
            (j['fallbackTranslations'] ?? const {}) as Map),
        saved: (j['saved'] ?? false) as bool,
        comments: ((j['comments'] ?? const []) as List)
            .map((e) => Comment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  /// Total komentar termasuk semua balasan.
  int get commentCount => CommentTree.count(comments);

  /// Menambah komentar baru. Bila [parentId] diisi, komentar menjadi balasan
  /// dari komentar tersebut; bila tidak, menjadi komentar tingkat atas.
  void addComment(Comment comment, {String? parentId}) {
    if (parentId == null) {
      comments = [...comments, comment];
    } else {
      comments = CommentTree.update(
        comments,
        parentId,
        (p) => p.copyWith(replies: [...p.replies, comment]),
      );
    }
  }

  /// Memberi vote (1 atau -1) pada komentar; vote sama dua kali = batal.
  void voteComment(String commentId, int vote) {
    comments = CommentTree.update(comments, commentId, (c) => c.voted(vote));
  }
}
