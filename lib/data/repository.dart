import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/comment.dart';
import '../config/constants.dart';
import '../models/app_notification.dart';
import '../models/message.dart';
import '../models/note.dart';
import '../models/post.dart';
import '../models/room.dart';
import '../models/user.dart';

/// Sumber data tunggal. Memuat JSON dari assets lalu menyimpan semua
/// perubahan (vote, komentar, simpan, teman, chat) hanya di memori.
class Repository extends ChangeNotifier {
  Repository._();

  List<User> _users = [];
  List<Post> _posts = [];
  List<Note> _notes = [];
  List<Room> _rooms = [];
  List<AppNotification> _notifications = [];

  /// friendId -> pesan chat 1-1
  final Map<String, List<Message>> _conversations = {};

  /// ID user yang sudah menjadi teman (urut sesuai ditambahkan).
  final List<String> _friendIds = [];

  int _idCounter = 0;

  static Future<Repository> load() async {
    final repo = Repository._();

    Future<dynamic> read(String name) async =>
        jsonDecode(await rootBundle.loadString('assets/data/$name'));

    repo._users = (await read('users.json') as List)
        .map((e) => User.fromJson(e as Map<String, dynamic>))
        .toList();
    repo._posts = (await read('posts.json') as List)
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList();
    repo._notes = (await read('notes.json') as List)
        .map((e) => Note.fromJson(e as Map<String, dynamic>))
        .toList();
    // Nama resmi rooms.json; room.json (lama) masih diterima.
    dynamic roomsJson;
    try {
      roomsJson = await read('rooms.json');
    } on FlutterError {
      roomsJson = await read('room.json');
    }
    repo._rooms = (roomsJson as List)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList();
    try {
      repo._notifications = (await read('notifications.json') as List)
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FlutterError {
      debugPrint('notifications.json belum ada.');
    }

    // messages.json: { "u2": [ ... ], ... } atau [{ "friendId": "u2", "messages": [ ... ] }, ...]
    final convs = await read('messages.json');
    if (convs is Map<String, dynamic>) {
      for (final entry in convs.entries) {
        final fid = entry.key;
        repo._conversations[fid] = (entry.value as List)
            .map((e) => Message.fromJson(e as Map<String, dynamic>))
            .toList();
        repo._friendIds.add(fid);
      }
    } else if (convs is List) {
      for (final c in convs) {
        final m = c as Map<String, dynamic>;
        final fid = m['friendId'] as String;
        repo._conversations[fid] = (m['messages'] as List)
            .map((e) => Message.fromJson(e as Map<String, dynamic>))
            .toList();
        // Teman awal = semua yang sudah punya percakapan.
        repo._friendIds.add(fid);
      }
    }
    return repo;
  }

  // ---------- Users ----------
  List<User> get users => List.unmodifiable(_users);

  User get currentUser => userById(AppConstants.activeUserId)!;

  User? userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  /// Nama penulis, aman bila id tidak ditemukan.
  String userName(String id) => userById(id)?.name ?? 'Unknown';

  /// Menyimpan perubahan profil user aktif (hanya di memori).
  void updateProfile({
    required String name,
    required String username,
    required String major,
    required String bio,
    required List<String> interests,
  }) {
    final i = _users.indexWhere((u) => u.id == AppConstants.activeUserId);
    if (i < 0) return;
    final old = _users[i];
    final cleanName = name.trim();
    final cleanUsername = username.trim().replaceFirst(RegExp(r'^@+'), '');
    _users[i] = old.copyWith(
      name: cleanName.isEmpty ? old.name : cleanName,
      username: cleanUsername.isEmpty ? old.username : cleanUsername,
      major: major.trim(),
      bio: bio.trim(),
      interests: List.of(interests),
    );
    notifyListeners();
  }

  // ---------- Posts ----------
  List<Post> get posts => List.unmodifiable(_posts);
  List<Post> postsBy(String userId) =>
      _posts.where((p) => p.authorId == userId).toList();
  List<Post> get savedPosts => _posts.where((p) => p.saved).toList();

  /// Daftar tag dinamis untuk chip filter.
  List<String> get postMajors =>
      (_posts.map((p) => p.majorTag).where((e) => e.isNotEmpty).toSet().toList()
        ..sort());
  List<String> get postCountries => (_posts
      .map((p) => p.countryTag)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort());

  Post? postById(String id) {
    for (final p in _posts) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Post baru muncul paling atas.
  Post createPost({
    required String title,
    required String caption,
    required String category,
    String majorTag = '',
    List<Uint8List> images = const [],
  }) {
    final post = Post(
      id: _newId('p'),
      authorId: AppConstants.activeUserId,
      title: title.trim(),
      caption: caption.trim(),
      imageBytes: List.of(images),
      category: category,
      majorTag: majorTag,
      countryTag: currentUser.country,
      lang: 'auto',
      timeLabel: 'Baru saja',
      score: 0,
    );
    _posts.insert(0, post);
    notifyListeners();
    return post;
  }

  void toggleSavePost(String postId) {
    final p = postById(postId);
    if (p == null) return;
    p.saved = !p.saved;
    notifyListeners();
  }

  /// [value] = 1 (upvote) atau -1 (downvote). Menekan lagi membatalkan.
  void vote(String postId, int value) {
    final p = postById(postId);
    if (p == null) return;
    final newVote = p.userVote == value ? 0 : value;
    p.score += newVote - p.userVote;
    p.userVote = newVote;
    notifyListeners();
  }

  void addComment(String postId, String text, {String lang = 'auto'}) {
    final p = postById(postId);
    if (p == null || text.trim().isEmpty) return;
    p.comments.add(Comment(
      id: _newId('c'),
      authorId: AppConstants.activeUserId,
      text: text.trim(),
      lang: lang,
    ));
    notifyListeners();
  }

  // ---------- Notes ----------
  List<Note> get notes => List.unmodifiable(_notes);

  Note? noteById(String id) {
    for (final n in _notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  List<Note> get savedNotes => _notes.where((n) => n.saved).toList();

  Note addNote({
    required String title,
    required String course,
    required NoteType type,
    required String content,
    Uint8List? fileBytes,
    Uint8List? coverBytes,
  }) {
    final me = currentUser;
    final note = Note(
      id: _newId('n'),
      ownerId: me.id,
      type: type,
      title: title.trim(),
      course: course.trim(),
      major: me.major,
      campus: me.campus,
      country: me.country,
      lang: 'auto',
      content: content,
      fileBytes: fileBytes,
      coverBytes: coverBytes,
    );
    _notes.insert(0, note);
    notifyListeners();
    return note;
  }

  void toggleSaveNote(String noteId) {
    final n = noteById(noteId);
    if (n == null) return;
    n.saved = !n.saved;
    notifyListeners();
  }

  // ---------- Friends & chat ----------
  List<User> get friends =>
      _friendIds.map(userById).whereType<User>().toList();

  bool isFriend(String userId) => _friendIds.contains(userId);

  /// Kandidat buddy = semua user selain diri sendiri dan yang sudah teman.
  List<User> get buddyCandidates => _users
      .where((u) =>
          u.id != AppConstants.activeUserId && !_friendIds.contains(u.id))
      .toList();

  /// Dipanggil tombol Sapa: kandidat menjadi teman.
  void addFriend(String userId) {
    if (_friendIds.contains(userId) || userId == AppConstants.activeUserId) {
      return;
    }
    _friendIds.add(userId);
    final chat = _conversations.putIfAbsent(userId, () => []);
    if (chat.isEmpty) {
      chat.add(Message(
        id: _newId('m'),
        senderId: userId,
        text: 'Hi Sari! Nice to connect with you. What are you studying lately?',
        lang: 'en',
        fallbackTranslations: const {
          'id': 'Hai Sari! Senang bisa terhubung. Lagi belajar apa belakangan ini?',
        },
        timeLabel: 'Baru saja',
        read: false,
      ));
    }
    notifyListeners();
  }

  List<Message> messagesWith(String friendId) =>
      _conversations.putIfAbsent(friendId, () => []);

  int unreadFrom(String friendId) {
    final chat = _conversations[friendId];
    if (chat == null) return 0;
    return chat
        .where((m) => m.senderId != AppConstants.activeUserId && !m.read)
        .length;
  }

  void markChatRead(String friendId) {
    final chat = _conversations[friendId];
    if (chat == null) return;
    var changed = false;
    for (final m in chat) {
      if (m.senderId != AppConstants.activeUserId && !m.read) {
        m.read = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void sendMessage(String friendId, String text, {String lang = 'auto'}) {
    if (text.trim().isEmpty) return;
    messagesWith(friendId).add(Message(
      id: _newId('m'),
      senderId: AppConstants.activeUserId,
      text: text.trim(),
      lang: lang,
      timeLabel: 'Baru saja',
    ));
    notifyListeners();
  }

  // ---------- Rooms ----------
  List<Room> get rooms => List.unmodifiable(_rooms);

  Room? roomById(String id) {
    for (final r in _rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  bool _isMine(Room r) =>
      r.ownerId == AppConstants.activeUserId ||
      r.memberIds.contains(AppConstants.activeUserId);

  /// Room yang saya buat atau ikuti.
  List<Room> get myRooms => _rooms.where(_isMine).toList();

  /// Room global yang belum diikuti, anggota terbanyak dulu.
  List<Room> get globalRooms =>
      _rooms.where((r) => r.isGlobal && !_isMine(r)).toList()
        ..sort((a, b) => b.memberCount.compareTo(a.memberCount));

  Room createRoom({
    required String name,
    required String topic,
    required bool isPrivate,
  }) {
    final room = Room(
      id: _newId('r'),
      name: name.trim(),
      topic: topic.trim(),
      isGlobal: !isPrivate,
      isPrivate: isPrivate,
      ownerId: AppConstants.activeUserId,
      memberIds: [AppConstants.activeUserId],
      inviteCode: isPrivate ? _newInviteCode() : '',
    );
    _rooms.insert(0, room);
    notifyListeners();
    return room;
  }

  void joinRoom(String roomId) {
    final r = roomById(roomId);
    if (r == null || _isMine(r)) return;
    r.memberIds.add(AppConstants.activeUserId);
    r.memberCount++;
    notifyListeners();
  }

  void leaveRoom(String roomId) {
    final r = roomById(roomId);
    if (r == null || !_isMine(r)) return;
    r.memberIds.remove(AppConstants.activeUserId);
    if (r.ownerId == AppConstants.activeUserId) r.ownerId = '';
    if (r.memberCount > 0) r.memberCount--;
    notifyListeners();
  }

  /// Mengembalikan roomId, atau null bila kode salah.
  String? joinByCode(String code) {
    final wanted = code.trim().toUpperCase();
    if (wanted.isEmpty) return null;
    for (final r in _rooms) {
      if (r.inviteCode.toUpperCase() == wanted) {
        joinRoom(r.id);
        return r.id;
      }
    }
    return null;
  }

  void sendRoomMessage(String roomId, String text, {String lang = 'auto'}) {
    final r = roomById(roomId);
    if (r == null || text.trim().isEmpty) return;
    r.messages.add(Message(
      id: _newId('m'),
      senderId: AppConstants.activeUserId,
      text: text.trim(),
      lang: lang,
      timeLabel: 'Baru saja',
    ));
    notifyListeners();
  }

  // ---------- Notifications ----------
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.read).length;

  void markAllNotificationsRead() {
    if (unreadCount == 0) return;
    for (final n in _notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  String _newInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  String _newId(String prefix) => '${prefix}_new_${_idCounter++}';

  // ---------- Komentar materi ----------
  void addNoteComment(
    String noteId,
    String text,
    String lang, {
    String? parentId,
  }) {
    final note = noteById(noteId);
    final trimmed = text.trim();
    if (note == null || trimmed.isEmpty) return;
    note.addComment(
      Comment(
        id: 'c_${DateTime.now().microsecondsSinceEpoch}',
        authorId: currentUser.id,
        text: trimmed,
        lang: lang,
        createdAt: DateTime.now(),
      ),
      parentId: parentId,
    );
    notifyListeners();
  }

  void voteNoteComment(String noteId, String commentId, int vote) {
    final note = noteById(noteId);
    if (note == null) return;
    note.voteComment(commentId, vote);
    notifyListeners();
  }
}
