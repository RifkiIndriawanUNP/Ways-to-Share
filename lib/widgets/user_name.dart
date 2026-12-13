import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repository.dart';
import '../navigation/app_routes.dart';

/// Nama orang. Ditekan membuka profilnya.
class UserName extends StatelessWidget {
  const UserName({super.key, required this.userId, this.style});

  final String userId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Repository>().userById(userId);
    return InkWell(
      onTap: user == null
          ? null
          : () => AppRoutes.openProfile(context, userId),
      child: Text(
        user?.name ?? 'Unknown',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style ?? const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
