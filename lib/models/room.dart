import 'message.dart';

class Room {
  final String id;
  final String name;
  final String topic;
  final String description;
  final bool isGlobal;
  final bool isPrivate;
  String ownerId; // kosong bila pembuatnya keluar
  final List<String> memberIds;
  int memberCount;
  final String inviteCode;
  final List<Message> messages;

  Room({
    required this.id,
    required this.name,
    required this.topic,
    this.description = '',
    this.isGlobal = false,
    this.isPrivate = false,
    this.ownerId = '',
    List<String>? memberIds,
    int? memberCount,
    this.inviteCode = '',
    List<Message>? messages,
  })  : memberIds = memberIds ?? [],
        memberCount = memberCount ?? memberIds?.length ?? 0,
        messages = messages ?? [];

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        name: j['name'] as String,
        topic: (j['topic'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        isGlobal: (j['isGlobal'] ?? false) as bool,
        isPrivate: (j['isPrivate'] ?? false) as bool,
        ownerId: (j['ownerId'] ?? '') as String,
        memberIds: List<String>.from((j['memberIds'] ?? const []) as List),
        memberCount: j['memberCount'] as int?,
        inviteCode: (j['inviteCode'] ?? '') as String,
        messages: ((j['messages'] ?? const []) as List)
            .map((m) => Message.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}
