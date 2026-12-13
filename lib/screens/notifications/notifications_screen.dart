import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/app_notification.dart';
import '../../navigation/app_routes.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/translatable_text.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// Tetap disorot selama tab terbuka, walau sudah ditandai dibaca.
  final Set<String> _fresh = {};

  void _open(AppNotification n) {
    switch (n.type) {
      case 'comment' || 'upvote':
        AppRoutes.openPost(context, n.targetId);
      case 'buddy':
        AppRoutes.openProfile(context, n.targetId);
      case 'room':
        AppRoutes.openRoom(context, n.targetId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final active =
        context.watch<AppState>().tabIndex == AppTabs.notifications;
    if (!active) {
      _fresh.clear();
    } else if (repo.unreadCount > 0) {
      _fresh.addAll(repo.notifications.where((n) => !n.read).map((n) => n.id));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) repo.markAllNotificationsRead();
      });
    }
    final items = repo.notifications;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: items.isEmpty
          ? const EmptyState(message: 'Belum ada notifikasi.')
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return Material(
                      key: ValueKey(n.id),
                      color: _fresh.contains(n.id)
                          ? AppColors.primarySoft
                          : AppColors.surface,
                      child: ListTile(
                        onTap: () => _open(n),
                        leading: UserAvatar(userId: n.actorId),
                        title: Align(
                          alignment: Alignment.centerLeft,
                          child: UserName(userId: n.actorId),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TranslatableText(
                              contentId: 'notif_${n.id}',
                              originalText: n.text,
                              sourceLang: n.lang,
                            ),
                            Text(n.timeLabel,
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}
