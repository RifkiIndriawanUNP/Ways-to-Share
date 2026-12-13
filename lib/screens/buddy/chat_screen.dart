import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/message_composer.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.friendId});

  final String friendId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scroll = ScrollController();
  int _lastCount = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<Repository>().markChatRead(widget.friendId);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _stickToBottom(int count) {
    if (count == _lastCount) return;
    final first = _lastCount == -1;
    _lastCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (first) {
        _scroll.jumpTo(max);
      } else {
        _scroll.animateTo(max,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final friend = repo.userById(widget.friendId);
    if (friend == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(message: 'Teman tidak ditemukan.'),
      );
    }
    final messages = repo.messagesWith(friend.id);
    _stickToBottom(messages.length);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(userId: friend.id, radius: 18),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserName(userId: friend.id),
                  Text(
                    '${friend.campus}, ${friend.country}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Column(
            children: [
              Expanded(
                child: messages.isEmpty
                    ? EmptyState(
                        message: 'Belum ada pesan dengan ${friend.name}.')
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final message = messages[i];
                          return MessageBubble(
                            key: ValueKey(message.id),
                            message: message,
                            isMine: message.senderId == repo.currentUser.id,
                            contentPrefix: 'chat_${friend.id}',
                          );
                        },
                      ),
              ),
              MessageComposer(
                onSend: (text) => repo.sendMessage(friend.id, text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
