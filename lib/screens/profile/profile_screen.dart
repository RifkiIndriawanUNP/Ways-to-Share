import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import 'user_profile_screen.dart';

/// Tab Profil saya. Seluruh tampilan ada di [ProfileView].
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    return Scaffold(
      body: ProfileView(
        user: repo.currentUser,
        isMe: true,
        bottomPadding: AppSpacing.navClearance,
      ),
    );
  }
}
