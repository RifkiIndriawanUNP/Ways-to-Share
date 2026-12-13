import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/repository.dart';
import 'navigation/nav_collapse.dart';
import 'providers/app_state.dart';
import 'screens/buddy/buddy_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/knowledge/knowledge_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'theme/app_theme.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'World to Share',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Urutan harus sama dengan konstanta di AppTabs.
  static const _screens = <Widget>[
    HomeScreen(),
    KnowledgeScreen(),
    BuddyScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  /// Tab baru dibangun saat pertama kali dibuka.
  final Set<int> _visited = {};

  int? _lastIndex;

  @override
  Widget build(BuildContext context) {
    final index = context.watch<AppState>().tabIndex;
    _visited.add(index);
    // Tab lain selalu mulai dengan navigasi penuh.
    if (_lastIndex != index) {
      _lastIndex = index;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => navCollapsed.value = false);
    }

    return Scaffold(
      extendBody: true,
      // MediaQuery asli dipakai lagi agar padding bawah tidak dobel:
      // layar tab memberi ruang sendiri lewat AppSpacing.navClearance.
      body: MediaQuery(
        data: MediaQuery.of(context),
        child: NavCollapseOnScroll(
          child: IndexedStack(
            index: index,
            children: [
              for (var i = 0; i < _screens.length; i++)
                _visited.contains(i) ? _screens[i] : const SizedBox.shrink(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _FloatingNav(index: index),
    );
  }
}

const _items = [
  (icon: Icons.home_outlined, active: Icons.home, label: 'Home'),
  (icon: Icons.inventory_2_outlined, active: Icons.inventory_2, label: 'Archive'),
  (icon: Icons.chat_bubble_outline, active: Icons.chat_bubble, label: 'Buddy'),
  (icon: Icons.notifications_none, active: Icons.notifications, label: 'Notifikasi'),
  (icon: Icons.person_outline, active: Icons.person, label: 'Profil'),
];

/// Kapsul melayang yang menyusut ke kiri menjadi lingkaran.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final hasUnread = context.watch<Repository>().unreadCount > 0;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height: kNavBottom + kNavHeight + safeBottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: LayoutBuilder(
            builder: (context, box) {
              final fullWidth = box.maxWidth - AppSpacing.lg * 2;
              return ValueListenableBuilder<bool>(
                valueListenable: navCollapsed,
                builder: (context, collapsed, _) => Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeInOutCubic,
                      left: collapsed ? kNavCollapsedLeft : AppSpacing.lg,
                      bottom: safeBottom +
                          kNavBottom +
                          (collapsed ? (kNavHeight - kNavCircle) / 2 : 0),
                      width: collapsed ? kNavCircle : fullWidth,
                      height: collapsed ? kNavCircle : kNavHeight,
                      child: _NavBar(
                        index: index,
                        collapsed: collapsed,
                        fullWidth: fullWidth,
                        hasUnread: hasUnread,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.index,
    required this.collapsed,
    required this.fullWidth,
    required this.hasUnread,
  });

  final int index;
  final bool collapsed;
  final double fullWidth;
  final bool hasUnread;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);
    const pad = AppSpacing.xs;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.soft,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.92),
              borderRadius: radius,
              border: Border.all(color: AppColors.divider),
            ),
            child: Stack(
              children: [
                // Lebar kapsul tetap, terpotong saat menyusut.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: fullWidth,
                  child: IgnorePointer(
                    ignoring: collapsed,
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: collapsed ? 140 : 260),
                      opacity: collapsed ? 0 : 1,
                      child: Padding(
                        padding: const EdgeInsets.all(pad),
                        child: _NavTrack(
                          width: fullWidth - pad * 2,
                          height: kNavHeight - pad * 2,
                          index: index,
                          hasUnread: hasUnread,
                        ),
                      ),
                    ),
                  ),
                ),
                // Lingkaran: hanya ikon tab aktif, ketuk untuk membuka.
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !collapsed,
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: collapsed ? 260 : 120),
                      opacity: collapsed ? 1 : 0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => navCollapsed.value = false,
                        child: Center(
                          child: Badge(
                            isLabelVisible:
                                index == AppTabs.notifications && hasUnread,
                            smallSize: 8,
                            backgroundColor: AppColors.danger,
                            child: Icon(_items[index].active,
                                size: 22, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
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

/// Lima tab dengan indikator yang bisa ditahan dan digeser.
class _NavTrack extends StatefulWidget {
  const _NavTrack({
    required this.width,
    required this.height,
    required this.index,
    required this.hasUnread,
  });

  final double width;
  final double height;
  final int index;
  final bool hasUnread;

  @override
  State<_NavTrack> createState() => _NavTrackState();
}

class _NavTrackState extends State<_NavTrack> {
  int? _hover; // tab di bawah jari
  double? _dragX; // posisi jari saat menggeser
  double _startX = 0;

  double get _itemWidth => widget.width / _items.length;

  int _nearest(double x) =>
      (x / _itemWidth).floor().clamp(0, _items.length - 1);

  void _select(int i) => context.read<AppState>().setTab(i);

  void _release() => setState(() {
        _hover = null;
        _dragX = null;
      });

  @override
  Widget build(BuildContext context) {
    final w = _itemWidth;
    final highlight = _hover ?? widget.index;
    final dragX = _dragX;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _startX = e.localPosition.dx;
        HapticFeedback.selectionClick();
        setState(() => _hover = _nearest(_startX));
      },
      onPointerMove: (e) {
        final x = e.localPosition.dx;
        final h = _nearest(x);
        if (h != _hover) HapticFeedback.selectionClick();
        setState(() {
          _hover = h;
          if (_dragX != null || (x - _startX).abs() > 6) _dragX = x;
        });
      },
      onPointerUp: (e) {
        _select(_nearest(e.localPosition.dx));
        _release();
      },
      onPointerCancel: (_) => _release(),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: dragX != null
                ? Duration.zero
                : const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            left: dragX != null
                ? (dragX - w / 2).clamp(0.0, widget.width - w)
                : highlight * w,
            top: 0,
            width: w,
            height: widget.height,
            child: AnimatedScale(
              scale: _hover != null ? 1.08 : 1,
              duration: const Duration(milliseconds: 200),
              child: const DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.primarySoft,
                  shape: StadiumBorder(),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                SizedBox(
                  width: w,
                  height: widget.height,
                  child: _NavItem(
                    icon: i == highlight ? _items[i].active : _items[i].icon,
                    label: _items[i].label,
                    selected: i == highlight,
                    showDot: i == AppTabs.notifications && widget.hasUnread,
                    onTap: () => _select(i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.showDot,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool showDot;
  final VoidCallback onTap; // dipakai pembaca layar

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Badge(
            isLabelVisible: showDot,
            smallSize: 8,
            backgroundColor: AppColors.danger,
            child: Icon(icon, size: 22, color: color),
          ),
          if (selected)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
        ],
      ),
    );
  }
}