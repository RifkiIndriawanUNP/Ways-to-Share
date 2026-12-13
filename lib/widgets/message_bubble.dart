import 'package:flutter/material.dart';

import '../models/message.dart';
import '../theme/app_theme.dart';
import 'translatable_text.dart';
import 'user_avatar.dart';
import 'user_name.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.contentPrefix,
    this.showSender = false,
  });

  final Message message;
  final bool isMine;
  final String contentPrefix;

  /// true di room: tampilkan avatar dan nama pengirim (bila bukan saya).
  final bool showSender;

  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(16);
    const tail = Radius.circular(4);
    final withSender = showSender && !isMine;

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: (MediaQuery.sizeOf(context).width * 0.72).clamp(0, 480),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: isMine ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          bottomLeft: isMine ? round : tail,
          bottomRight: isMine ? tail : round,
        ),
        boxShadow: isMine ? null : AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withSender)
            UserName(
              userId: message.senderId,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          TranslatableText(
            contentId: '${contentPrefix}_${message.id}',
            originalText: message.text,
            sourceLang: message.lang,
            fallbackTranslations: message.fallbackTranslations,
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (withSender) ...[
            UserAvatar(userId: message.senderId, radius: 14),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}
