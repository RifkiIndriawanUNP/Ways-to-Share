class Comment {
  final String id;
  final String authorId;
  final String text;
  final String lang;
  final Map<String, String> fallbackTranslations;

  /// Skor bersih (sudah termasuk vote milik pengguna saat ini).
  final int score;

  /// Vote pengguna saat ini: 1 = upvote, -1 = downvote, 0 = belum vote.
  final int myVote;

  /// Waktu komentar dibuat. Null bila tidak diketahui.
  final DateTime? createdAt;

  /// Balasan untuk komentar ini (satu tingkat di bawahnya).
  final List<Comment> replies;

  const Comment({
    required this.id,
    required this.authorId,
    required this.text,
    required this.lang,
    this.fallbackTranslations = const {},
    this.score = 0,
    this.myVote = 0,
    this.createdAt,
    this.replies = const [],
  });

  factory Comment.fromJson(Map<String, dynamic> j) {
    final minutesAgo = j['minutesAgo'];
    return Comment(
      id: j['id'] as String,
      authorId: j['authorId'] as String,
      text: j['text'] as String,
      lang: (j['lang'] ?? 'id') as String,
      fallbackTranslations: Map<String, String>.from(
          (j['fallbackTranslations'] ?? const {}) as Map),
      score: ((j['score'] ?? 0) as num).toInt(),
      createdAt: minutesAgo is num
          ? DateTime.now().subtract(Duration(minutes: minutesAgo.toInt()))
          : null,
      replies: ((j['replies'] ?? const []) as List)
          .map((e) => Comment.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  Comment copyWith({
    int? score,
    int? myVote,
    List<Comment>? replies,
  }) =>
      Comment(
        id: id,
        authorId: authorId,
        text: text,
        lang: lang,
        fallbackTranslations: fallbackTranslations,
        score: score ?? this.score,
        myVote: myVote ?? this.myVote,
        createdAt: createdAt,
        replies: replies ?? this.replies,
      );

  /// Hasil setelah pengguna menekan upvote ([vote] = 1) atau downvote
  /// ([vote] = -1). Menekan vote yang sama sekali lagi membatalkannya.
  Comment voted(int vote) {
    final next = myVote == vote ? 0 : vote;
    return copyWith(score: score + next - myVote, myVote: next);
  }

  /// Jumlah komentar ini ditambah seluruh balasannya.
  int get totalCount =>
      1 + replies.fold<int>(0, (sum, r) => sum + r.totalCount);
}

/// Fungsi bantu untuk pohon komentar yang tidak dapat diubah (immutable).
class CommentTree {
  const CommentTree._();

  /// Mengganti komentar ber-[id] di mana pun posisinya dengan hasil [fn].
  static List<Comment> update(
    List<Comment> list,
    String id,
    Comment Function(Comment) fn,
  ) =>
      list.map((c) {
        if (c.id == id) return fn(c);
        if (c.replies.isEmpty) return c;
        return c.copyWith(replies: update(c.replies, id, fn));
      }).toList();

  static int count(List<Comment> list) =>
      list.fold<int>(0, (sum, c) => sum + c.totalCount);
}
