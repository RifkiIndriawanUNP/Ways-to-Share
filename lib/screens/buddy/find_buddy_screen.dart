import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/user.dart';
import '../../navigation/app_routes.dart';
import '../../providers/app_state.dart';
import '../../services/ai_features.dart';
import '../../theme/app_theme.dart';
import '../../widgets/buddy_card.dart';

class FindBuddyScreen extends StatefulWidget {
  const FindBuddyScreen({super.key});

  @override
  State<FindBuddyScreen> createState() => _FindBuddyScreenState();
}

class _FindBuddyScreenState extends State<FindBuddyScreen> {
  List<BuddyMatch> _matches = [];
  bool _loading = false;
  bool _usedFallback = false;

  Future<void> _search() async {
    final repo = context.read<Repository>();
    final ai = context.read<AiFeatures>();
    final lang = context.read<AppState>().targetLang;
    final me = repo.currentUser;
    final candidates = repo.buddyCandidates;

    setState(() => _loading = true);

    var matches = <BuddyMatch>[];
    try {
      final ids = candidates.map((u) => u.id).toSet();
      final result = await ai.matchBuddies(
        me: me.toJson(),
        candidates: [for (final u in candidates) u.toJson()],
        targetLang: lang,
      );
      // buang ID karangan model
      matches = result.where((m) => ids.contains(m.userId)).take(3).toList();
    } catch (e) {
      debugPrint('matchBuddies gagal: $e');
    }

    if (!mounted) return;
    setState(() {
      _usedFallback = matches.isEmpty || matches.any((m) => m.isFallback);
      _matches = matches.isEmpty ? _localMatches(me, candidates) : matches;
      _loading = false;
    });
  }

  /// Cadangan tanpa AI: urutkan berdasarkan minat yang sama.
  List<BuddyMatch> _localMatches(User me, List<User> candidates) {
    final mine = me.interests.toSet();
    List<String> shared(User u) => u.interests.where(mine.contains).toList();

    final sorted = [...candidates]
      ..sort((a, b) => shared(b).length.compareTo(shared(a).length));

    return sorted.take(3).map((u) {
      final same = shared(u);
      return BuddyMatch(
        userId: u.id,
        score: (60 + same.length * 10).clamp(0, 95),
        reason: same.isEmpty
            ? 'Bisa bertukar pengalaman kampus dari ${u.country}.'
            : 'Sama-sama tertarik pada ${same.join(', ')}.',
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final mine = repo.currentUser.interests.toSet();

    return Scaffold(
      appBar: AppBar(title: const Text('Cari Buddy')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              FilledButton.icon(
                onPressed: _loading ? null : _search,
                icon: const Icon(Icons.auto_awesome),
                label: Text(_matches.isEmpty ? 'Cari Buddy' : 'Cari lagi'),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_matches.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    'Tekan Cari Buddy untuk mendapat 3 teman belajar yang paling cocok.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else ...[
                if (_usedFallback)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      'Gemini belum bisa dihubungi. Ini hasil berdasarkan minat yang sama.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                for (final match in _matches)
                  if (repo.userById(match.userId) case final user?)
                    BuddyCard(
                      key: ValueKey(match.userId),
                      user: user,
                      score: match.score,
                      reason: match.reason,
                      sharedInterests:
                          user.interests.where(mine.contains).toList(),
                      connected: repo.isFriend(match.userId),
                      onGreet: () => repo.addFriend(match.userId),
                      onChat: () => AppRoutes.openChat(context, match.userId),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
