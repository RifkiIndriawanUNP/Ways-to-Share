import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/room.dart';
import '../../navigation/app_routes.dart';
import '../../providers/app_state.dart';
import '../../services/ai_features.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/message_composer.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

enum _RoomMenu { members, copyCode, leave }

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final _scroll = ScrollController();
  int _lastCount = -1;
  RoomSummary? _summary;
  String? _summaryLang;
  bool _loading = false;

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

  Future<void> _summarize() async {
    final ai = context.read<AiFeatures>();
    final repo = context.read<Repository>();
    final room = repo.roomById(widget.roomId);
    if (room == null) return;
    final lang = context.read<AppState>().targetLang;
    setState(() => _loading = true);

    RoomSummary? summary;
    try {
      summary = await ai.summarizeRoom(
        topic: room.topic,
        messages: [
          for (final m in room.messages)
            (sender: repo.userName(m.senderId), text: m.text),
        ],
        targetLang: lang,
      );
    } catch (e) {
      debugPrint('summarizeRoom gagal: $e');
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (summary != null) {
        _summary = summary;
        _summaryLang = lang;
      }
    });

    if (summary == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal merangkum. Cek koneksi, lalu tekan Rangkum lagi.'),
        ),
      );
    }
  }

  void _showMembers(Room room) {
    final ids = <String>{
      if (room.ownerId.isNotEmpty) room.ownerId,
      ...room.memberIds,
    }.toList();
    final others = room.memberCount - ids.length;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.6,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
            children: [
              Text(
                'Anggota (${room.memberCount})',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final id in ids)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: UserAvatar(userId: id, radius: 20),
                  title: UserName(userId: id),
                  trailing: id == room.ownerId
                      ? const Text('Pembuat',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary))
                      : null,
                  onTap: () => AppRoutes.openProfile(sheetContext, id),
                ),
              if (others > 0)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    'dan $others anggota lainnya',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Kode undangan disalin')));
  }

  Future<void> _leave(Room room) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari room?'),
        content: Text(room.isPrivate
            ? 'Kamu hanya bisa bergabung lagi dengan kode undangan.'
            : 'Kamu bisa bergabung lagi kapan saja dari Room global.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<Repository>().leaveRoom(room.id);
    Navigator.of(context).pop();
  }

  Widget _summaryCard() {
    final summary = _summary!;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.35,
      ),
      child: Card(
        margin: const EdgeInsets.all(AppSpacing.md),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(summary.summary),
                    if (summary.actionItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'Tindak lanjut:',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final item in summary.actionItems)
                        SelectableText('• $item'),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup ringkasan',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _summary = null),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _joinBar(Room room, Repository repo) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (room.description.isNotEmpty) ...[
                Text(room.description,
                    style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pratinjau · ${room.memberCount} member',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => repo.joinRoom(room.id),
                    child: const Text('Gabung'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final room = repo.roomById(widget.roomId);
    if (room == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(message: 'Room tidak ditemukan.'),
      );
    }
    final messages = room.messages;
    final isMember = repo.myRooms.any((r) => r.id == room.id);
    final currentLang = context.watch<AppState>().targetLang;
    _stickToBottom(messages.length);

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: () => _showMembers(room),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(room.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                '${room.memberCount} member',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _loading || messages.isEmpty ? null : _summarize,
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('Rangkum'),
          ),
          PopupMenuButton<_RoomMenu>(
            onSelected: (v) {
              switch (v) {
                case _RoomMenu.members:
                  _showMembers(room);
                case _RoomMenu.copyCode:
                  _copyCode(room.inviteCode);
                case _RoomMenu.leave:
                  _leave(room);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: _RoomMenu.members, child: Text('Anggota')),
              if (isMember && room.isPrivate && room.inviteCode.isNotEmpty)
                const PopupMenuItem(
                    value: _RoomMenu.copyCode,
                    child: Text('Salin kode undangan')),
              if (isMember)
                const PopupMenuItem(
                    value: _RoomMenu.leave, child: Text('Keluar dari room')),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Column(
            children: [
              if (_loading) const LinearProgressIndicator(),
              if (_summary != null && _summaryLang == currentLang)
                _summaryCard(),
              Expanded(
                child: messages.isEmpty
                    ? const EmptyState(message: 'Belum ada pesan di room ini.')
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
                            showSender: true,
                            contentPrefix: 'room_${room.id}',
                          );
                        },
                      ),
              ),
              if (isMember)
                MessageComposer(
                  onSend: (text) => repo.sendRoomMessage(room.id, text),
                )
              else
                _joinBar(room, repo),
            ],
          ),
        ),
      ),
    );
  }
}
