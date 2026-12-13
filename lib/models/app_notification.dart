class AppNotification {
  final String id;
  final String type; // comment | upvote | buddy | room
  final String actorId;
  final String targetId; // post (comment/upvote), user (buddy), room (room)
  final String text;
  final String lang;
  final String timeLabel;
  bool read;

  AppNotification({
    required this.id,
    required this.type,
    required this.actorId,
    required this.targetId,
    required this.text,
    required this.lang,
    required this.timeLabel,
    this.read = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        type: j['type'] as String,
        actorId: (j['actorId'] ?? '') as String,
        targetId: (j['targetId'] ?? '') as String,
        text: (j['text'] ?? '') as String,
        lang: (j['lang'] ?? 'id') as String,
        timeLabel: (j['timeLabel'] ?? '') as String,
        read: (j['read'] ?? false) as bool,
      );
}
