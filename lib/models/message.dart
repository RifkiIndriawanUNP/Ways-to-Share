class Message {
  final String id;
  final String senderId;
  final String text;
  final String lang;
  final Map<String, String> fallbackTranslations;
  final String timeLabel;
  bool read;

  Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.lang,
    this.fallbackTranslations = const {},
    this.timeLabel = '',
    this.read = true,
  });

  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: j['id'] as String,
        senderId: j['senderId'] as String,
        text: j['text'] as String,
        lang: (j['lang'] ?? 'id') as String,
        fallbackTranslations: Map<String, String>.from(
            (j['fallbackTranslations'] ?? const {}) as Map),
        timeLabel: (j['timeLabel'] ?? '') as String,
        read: (j['read'] ?? true) as bool,
      );
}
