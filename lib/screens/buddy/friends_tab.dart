import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/message.dart';
import '../../models/user.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

class FriendsTab extends StatelessWidget {
  const FriendsTab({super.key, this.query = ''});

  final String query;

  static int _messageOrder(Message m) {
    if (m.id.startsWith('m_new_')) {
      final seq = int.tryParse(m.id.substring(6)) ?? 0;
      return 1000000 + seq;
    }
    final label = m.timeLabel.trim();
    if (label == 'Baru saja') return 900000;
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(label);
    if (match != null) {
      final h = int.parse(match.group(1)!);
      final min = int.parse(match.group(2)!);
      return 1000 + h * 60 + min;
    }
    if (label.toLowerCase() == 'kemarin') return 500;
    return label.isEmpty ? 0 : 100;
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final allFriends = repo.friends;

    if (allFriends.isEmpty) {
      return EmptyState(
        message: 'Belum ada teman. Cari teman belajar yang cocok denganmu.',
        actionLabel: 'Cari Buddy',
        onAction: () => AppRoutes.openFindBuddy(context),
      );
    }

    final q = query.trim().toLowerCase();
    final friends = allFriends
        .where((f) => q.isEmpty || f.name.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        final ma = repo.messagesWith(a.id);
        final mb = repo.messagesWith(b.id);
        final ra = ma.isEmpty ? -1 : _messageOrder(ma.last);
        final rb = mb.isEmpty ? -1 : _messageOrder(mb.last);
        return rb.compareTo(ra);
      });

    if (friends.isEmpty) {
      return const EmptyState(message: 'Tidak ada teman yang cocok.');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.navClearance + 72,
      ),
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg + AppSpacing.sm),
            boxShadow: AppShadows.soft,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < friends.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    indent: AppSpacing.lg + 52 + AppSpacing.md,
                    endIndent: AppSpacing.lg,
                    color: AppColors.divider,
                  ),
                _FriendRow(friend: friends[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.friend});

  final User friend;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final messages = repo.messagesWith(friend.id);
    final last = messages.isEmpty ? null : messages.last;
    final unread = repo.unreadFrom(friend.id);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => AppRoutes.openChat(context, friend.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              UserAvatar(userId: friend.id, radius: 26),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: UserName(
                            userId: friend.id,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (friend.country.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              friend.country,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      last == null ? 'Belum ada pesan' : last.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            unread > 0 ? FontWeight.w600 : FontWeight.w400,
                        color: unread > 0
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (last != null && last.timeLabel.isNotEmpty)
                    Text(
                      last.timeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            unread > 0 ? FontWeight.w600 : FontWeight.w400,
                        color: unread > 0
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  if (unread > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$unread',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
