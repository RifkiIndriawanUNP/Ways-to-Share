import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/room_tile.dart';

class RoomsTab extends StatelessWidget {
  const RoomsTab({super.key, this.query = ''});

  final String query;

  Future<void> _joinByCode(BuildContext context) async {
    final roomId = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinCodeDialog(),
    );
    if (roomId != null && context.mounted) {
      AppRoutes.openRoom(context, roomId);
    }
  }

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xs,
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );

  static const _rowDivider = Divider(
    height: 1,
    indent: AppSpacing.lg + 52 + AppSpacing.md,
    endIndent: AppSpacing.lg,
    color: AppColors.divider,
  );

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final q = query.trim().toLowerCase();
    final mine = repo.myRooms
        .where((r) => q.isEmpty || r.name.toLowerCase().contains(q))
        .toList();
    final global = repo.globalRooms
        .where((r) => q.isEmpty || r.name.toLowerCase().contains(q))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.navClearance + 72,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => AppRoutes.openCreateRoom(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat room'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _joinByCode(context),
                icon: const Icon(Icons.vpn_key_outlined, size: 18),
                label: const Text('Gabung dengan kode'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg + AppSpacing.sm),
            boxShadow: AppShadows.soft,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header('Room saya'),
              if (mine.isEmpty)
                _empty(q.isEmpty
                    ? 'Kamu belum punya room. Buat satu atau gabung ke room global.'
                    : 'Tidak ada room yang cocok.')
              else
                for (var i = 0; i < mine.length; i++) ...[
                  if (i > 0) _rowDivider,
                  RoomTile(
                    key: ValueKey('mine_${mine[i].id}'),
                    room: mine[i],
                    onTap: () => AppRoutes.openRoom(context, mine[i].id),
                  ),
                ],
              const Divider(height: 1, color: AppColors.divider),
              _header('Room global'),
              if (global.isEmpty)
                _empty(q.isEmpty
                    ? 'Semua room global sudah kamu ikuti.'
                    : 'Tidak ada room global yang cocok.')
              else
                for (var i = 0; i < global.length; i++) ...[
                  if (i > 0) _rowDivider,
                  RoomTile(
                    key: ValueKey('global_${global[i].id}'),
                    room: global[i],
                    onTap: () => AppRoutes.openRoom(context, global[i].id),
                    onJoin: () {
                      repo.joinRoom(global[i].id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Bergabung ke ${global[i].name}'),
                        ),
                      );
                    },
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _JoinCodeDialog extends StatefulWidget {
  const _JoinCodeDialog();

  @override
  State<_JoinCodeDialog> createState() => _JoinCodeDialogState();
}

class _JoinCodeDialogState extends State<_JoinCodeDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final id = context.read<Repository>().joinByCode(_controller.text);
    if (id == null) {
      setState(() => _error = 'Kode tidak ditemukan. Periksa lagi kodenya.');
    } else {
      Navigator.of(context).pop(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Gabung dengan kode'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          hintText: 'Kode undangan',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Gabung')),
      ],
    );
  }
}
