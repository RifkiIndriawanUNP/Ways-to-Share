import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../data/repository.dart';
import '../../models/comment.dart';
import '../../models/post.dart';
import '../../models/user.dart';
import '../../navigation/app_routes.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/note_card.dart';
import '../../widgets/tag_chip.dart';
import '../../widgets/translatable_text.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/user_name.dart';

enum _ProfileTab { posts, saved, comments }

/// Profil orang lain, atau profil sendiri bila [userId] adalah user aktif.
class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final user = repo.userById(userId);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const EmptyState(message: 'Pengguna tidak ditemukan.'),
      );
    }
    return Scaffold(
      body: ProfileView(
        user: user,
        isMe: userId == repo.currentUser.id,
        showBack: true,
        bottomPadding: AppSpacing.lg,
      ),
    );
  }
}

/// Tampilan profil bersama: banner, avatar, info, minat, lalu tab yang
/// menempel saat digulir. Dipakai [UserProfileScreen] dan ProfileScreen.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.user,
    required this.isMe,
    this.showBack = false,
    this.bottomPadding = 0,
  });

  final User user;
  final bool isMe;

  /// Tombol kembali di banner (untuk layar yang di-push).
  final bool showBack;

  /// Ruang kosong di bawah isi tab.
  final double bottomPadding;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _index = 0;

  List<_ProfileTab> get _kinds => widget.isMe
      ? const [_ProfileTab.posts, _ProfileTab.saved, _ProfileTab.comments]
      : const [_ProfileTab.posts, _ProfileTab.comments];

  static String _label(_ProfileTab t) {
    switch (t) {
      case _ProfileTab.posts:
        return 'Postingan';
      case _ProfileTab.saved:
        return 'Tersimpan';
      case _ProfileTab.comments:
        return 'Komentar';
    }
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _kinds.length, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Consumer<AppState>(
        builder: (context, state, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pengaturan',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: state.targetLang,
                  decoration:
                      const InputDecoration(labelText: 'Bahasa terjemahan'),
                  items: [
                    for (final e in AppConstants.languages.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (code) {
                    if (code != null) state.setTargetLang(code);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _action(BuildContext context, Repository repo, User user) {
    if (widget.isMe) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
        onPressed: () => AppRoutes.openEditProfile(context),
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit profil'),
      );
    }
    final friend = repo.isFriend(user.id);
    return FilledButton.icon(
      style: FilledButton.styleFrom(shape: const StadiumBorder()),
      onPressed: () => friend
          ? AppRoutes.openChat(context, user.id)
          : repo.addFriend(user.id),
      icon: Icon(
          friend ? Icons.chat_bubble_outline : Icons.waving_hand_outlined,
          size: 18),
      label: Text(friend ? 'Chat' : 'Sapa'),
    );
  }

  Widget _info(BuildContext context, Repository repo, User user) {
    final secondary = const TextStyle(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserName(
            userId: user.id,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            [
              '@${user.username}',
              if (user.major.isNotEmpty) user.major,
            ].join(' · '),
            style: secondary,
          ),
          const SizedBox(height: AppSpacing.md),
          if (user.campus.isNotEmpty)
            Row(children: [
              const Icon(Icons.school_outlined,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(child: Text(user.campus)),
            ]),
          if (user.country.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                const Icon(Icons.public,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Flexible(child: Text(user.country)),
              ]),
            ),
          if (user.bio.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            TranslatableText(
              contentId: 'bio_${user.id}',
              originalText: user.bio,
              sourceLang: 'auto',
            ),
          ],
          if (widget.isMe) ...[
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: () {
                if (widget.showBack) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
                context.read<AppState>().setTab(AppTabs.buddy);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.people_outline, size: 18),
                  const SizedBox(width: 6),
                  Text('${repo.friends.length} teman'),
                  const Icon(Icons.chevron_right, size: 18),
                ]),
              ),
            ),
          ],
          if (user.interests.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [for (final i in user.interests) TagChip(label: i)],
            ),
          ],
        ],
      ),
    );
  }

  Widget _header(BuildContext context, Repository repo, User user) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 140 + top,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                ),
              ),
              if (widget.showBack)
                Positioned(
                  top: top + AppSpacing.sm,
                  left: AppSpacing.md,
                  child: _RoundButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              if (widget.isMe)
                Positioned(
                  top: top + AppSpacing.sm,
                  right: AppSpacing.md,
                  child: _RoundButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Pengaturan',
                    onPressed: _openSettings,
                  ),
                ),
              Positioned(
                left: AppSpacing.lg,
                bottom: -44,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(userId: user.id, radius: 38),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            child: SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerRight,
                child: _action(context, repo, user),
              ),
            ),
          ),
          _info(context, repo, user),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
        child: Text(text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );

  Widget _hint(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Text(text),
      );

  List<_UserComment> _commentsBy(Repository repo, String userId) {
    final out = <_UserComment>[];
    void walk(Post post, List<Comment> list) {
      for (final c in list) {
        if (c.authorId == userId) out.add(_UserComment(post, c));
        walk(post, c.replies);
      }
    }

    for (final p in repo.posts) {
      walk(p, p.comments);
    }
    return out;
  }

  List<Widget> _content(
      BuildContext context, Repository repo, User user, _ProfileTab kind) {
    switch (kind) {
      case _ProfileTab.posts:
        final list = repo.postsBy(user.id);
        if (list.isEmpty) {
          return [
            EmptyState(
              message: widget.isMe
                  ? 'Kamu belum membuat postingan.'
                  : 'Belum ada postingan.',
            ),
          ];
        }
        return [for (final p in list) _PostItem(key: ValueKey(p.id), post: p)];
      case _ProfileTab.saved:
        final posts = repo.savedPosts;
        final notes = repo.savedNotes;
        return [
          _sectionTitle('Post tersimpan'),
          if (posts.isEmpty) _hint('Simpan postingan agar muncul di sini.'),
          for (final p in posts) _PostItem(key: ValueKey('s_${p.id}'), post: p),
          _sectionTitle('Materi tersimpan'),
          if (notes.isEmpty)
            _hint('Simpan materi dari Archive agar muncul di sini.')
          else
            NoteGrid(notes: notes, embedded: true),
        ];
      case _ProfileTab.comments:
        final list = _commentsBy(repo, user.id);
        if (list.isEmpty) {
          return [const EmptyState(message: 'Belum ada komentar.')];
        }
        return [
          for (final uc in list)
            _CommentItem(key: ValueKey(uc.comment.id), item: uc),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final user = repo.userById(widget.user.id) ?? widget.user;
    final kinds = _kinds;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context, repo, user)),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabsDelegate(
                TabBar(
                  controller: _tabs,
                  onTap: (i) => setState(() => _index = i),
                  tabs: [for (final k in kinds) Tab(text: _label(k))],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildListDelegate(
                _content(context, repo, user, kinds[_index]),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: widget.bottomPadding)),
          ],
        ),
      ),
    );
  }
}

class _UserComment {
  const _UserComment(this.post, this.comment);

  final Post post;
  final Comment comment;
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      Material(color: AppColors.surface, child: tabBar);

  @override
  bool shouldRebuild(covariant _TabsDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface.withAlpha(225),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, color: Theme.of(context).colorScheme.onSurface),
          onPressed: onPressed,
        ),
      );
}

/// Item post ringkas: badge kategori, judul (maks 2 baris), lalu waktu,
/// skor, dan jumlah komentar. Tanpa foto dan caption.
class _PostItem extends StatelessWidget {
  const _PostItem({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final title = post.title.isNotEmpty ? post.title : post.caption;
    return InkWell(
      onTap: () => AppRoutes.openPost(context, post.id),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
                color: Theme.of(context).dividerColor, width: 0.8),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.category.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  post.category,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${post.timeLabel} · ${post.score} suara · '
              '${post.comments.length} komentar',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Komentar yang ditulis pengguna; ditekan membuka postnya.
class _CommentItem extends StatelessWidget {
  const _CommentItem({super.key, required this.item});

  final _UserComment item;

  @override
  Widget build(BuildContext context) {
    final title =
        item.post.title.isNotEmpty ? item.post.title : item.post.caption;
    return InkWell(
      onTap: () => AppRoutes.openPost(context, item.post.id),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
                color: Theme.of(context).dividerColor, width: 0.8),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.comment.text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.subdirectory_arrow_right,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
