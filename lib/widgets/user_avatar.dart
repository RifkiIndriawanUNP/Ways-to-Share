import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repository.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';

/// Foto orang (atau inisial). Ditekan membuka profilnya.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.userId, this.radius = 20});

  final String userId;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Repository>().userById(userId);
    final asset = user?.avatarAsset ?? '';

    final initials = ColoredBox(
      color: AppColors.primarySoft,
      child: Center(
        child: Text(
          user?.initials ?? '?',
          style: TextStyle(
            fontSize: radius * 0.7,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: 'Profil ${user?.name ?? 'tidak dikenal'}',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: user == null
            ? null
            : () => AppRoutes.openProfile(context, userId),
        child: ClipOval(
          child: SizedBox.square(
            dimension: radius * 2,
            child: asset.isEmpty
                ? initials
                : Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => initials,
                  ),
          ),
        ),
      ),
    );
  }
}
