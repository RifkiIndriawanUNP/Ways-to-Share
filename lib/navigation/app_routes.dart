import 'package:flutter/material.dart';

import '../screens/buddy/chat_screen.dart';
import '../screens/buddy/create_room_screen.dart';
import '../screens/buddy/find_buddy_screen.dart';
import '../screens/buddy/room_screen.dart';
import '../screens/home/create_post_screen.dart';
import '../screens/home/post_detail_screen.dart';
import '../screens/home/search_screen.dart';
import '../screens/knowledge/note_detail_screen.dart';
import '../screens/knowledge/note_reader_screen.dart';
import '../screens/knowledge/upload_note_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/user_profile_screen.dart';

/// Satu-satunya pintu navigasi antar layar.
class AppRoutes {
  static Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => screen));

  static Future<void> openProfile(BuildContext context, String userId) =>
      _push(context, UserProfileScreen(userId: userId));

  static Future<void> openEditProfile(BuildContext context) =>
      _push(context, const EditProfileScreen());

  static Future<void> openPost(BuildContext context, String postId) =>
      _push(context, PostDetailScreen(postId: postId));

  /// Tanpa argumen: pencarian kosong. Dengan [category], [major], atau
  /// [country]: pencarian terbuka dengan filter itu sudah aktif.
  static Future<void> openSearch(
    BuildContext context, {
    String? category,
    String? major,
    String? country,
  }) =>
      _push(
        context,
        SearchScreen(
          initialCategory: category,
          initialMajor: major,
          initialCountry: country,
        ),
      );

  static Future<void> openCreatePost(BuildContext context) =>
      _push(context, const CreatePostScreen());

  static Future<void> openNote(BuildContext context, String noteId) =>
      _push(context, NoteDetailScreen(noteId: noteId));

  static Future<void> openNoteReader(BuildContext context, String noteId) =>
      _push(context, NoteReaderScreen(noteId: noteId));

  static Future<void> openUploadNote(BuildContext context) =>
      _push(context, const UploadNoteScreen());

  static Future<void> openFindBuddy(BuildContext context) =>
      _push(context, const FindBuddyScreen());

  static Future<void> openChat(BuildContext context, String friendId) =>
      _push(context, ChatScreen(friendId: friendId));

  static Future<void> openRoom(BuildContext context, String roomId) =>
      _push(context, RoomScreen(roomId: roomId));

  static Future<void> openCreateRoom(BuildContext context) =>
      _push(context, const CreateRoomScreen());
}
