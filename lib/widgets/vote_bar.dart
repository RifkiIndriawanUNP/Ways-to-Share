import 'package:flutter/material.dart';

import 'vote_icon.dart';

class VoteBar extends StatelessWidget {
  const VoteBar({
    super.key,
    required this.score,
    required this.userVote,
    required this.onVote,
  });

  final int score;

  /// -1, 0, atau 1.
  final int userVote;

  /// Mengirim 1 (upvote) atau -1 (downvote).
  final ValueChanged<int> onVote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Upvote',
          icon: VoteIcon(active: userVote == 1),
          color: userVote == 1 ? colors.primary : colors.onSurfaceVariant,
          onPressed: () => onVote(1),
        ),
        Text('$score', style: Theme.of(context).textTheme.titleSmall),
        IconButton(
          tooltip: 'Downvote',
          icon: VoteIcon(down: true, active: userVote == -1),
          color: userVote == -1 ? colors.error : colors.onSurfaceVariant,
          onPressed: () => onVote(-1),
        ),
      ],
    );
  }
}