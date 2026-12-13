import 'package:flutter/material.dart';

import '../models/user.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import 'tag_chip.dart';
import 'user_avatar.dart';
import 'user_name.dart';

/// Kartu kandidat buddy + alasan dari AI. Kartu menuju profil;
/// tombol Sapa berubah menjadi Chat setelah terhubung.
class BuddyCard extends StatelessWidget {
  const BuddyCard({
    super.key,
    required this.user,
    required this.score,
    required this.reason,
    required this.connected,
    required this.onGreet,
    required this.onChat,
    this.sharedInterests = const [],
  });

  final User user;
  final int score; // 0-100
  final String reason;
  final bool connected;
  final VoidCallback onGreet;
  final VoidCallback onChat;
  final List<String> sharedInterests; // minat yang sama dengan saya

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => AppRoutes.openProfile(context, user.id),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(userId: user.id, radius: 24),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserName(userId: user.id),
                          const SizedBox(height: 2),
                          Text(
                            '${user.major} · ${user.campus}, ${user.country}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '$score% cocok',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(reason, style: const TextStyle(height: 1.4)),
                if (user.interests.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final interest in user.interests)
                        TagChip(
                          label: interest,
                          color: sharedInterests.contains(interest)
                              ? AppColors.accent
                              : AppColors.primary,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerRight,
                  child: connected
                      ? OutlinedButton.icon(
                          onPressed: onChat,
                          icon: const Icon(Icons.chat_bubble_outline,
                              size: 18),
                          label: const Text('Chat'),
                        )
                      : FilledButton.icon(
                          onPressed: onGreet,
                          icon: const Icon(Icons.waving_hand, size: 18),
                          label: const Text('Sapa'),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
