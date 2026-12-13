import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/room.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_theme.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _name = TextEditingController();
  final _topic = TextEditingController();
  bool _isPrivate = false;
  String? _nameError;
  String? _topicError;
  Room? _created; // room privat yang baru dibuat -> tampilkan kode

  @override
  void dispose() {
    _name.dispose();
    _topic.dispose();
    super.dispose();
  }

  void _create() {
    final name = _name.text.trim();
    final topic = _topic.text.trim();
    setState(() {
      _nameError = name.isEmpty ? 'Nama room wajib diisi.' : null;
      _topicError = topic.isEmpty ? 'Topik wajib diisi.' : null;
    });
    if (name.isEmpty || topic.isEmpty) return;

    final room = context
        .read<Repository>()
        .createRoom(name: name, topic: topic, isPrivate: _isPrivate);

    if (room.isPrivate) {
      setState(() => _created = room);
    } else {
      final navigator = Navigator.of(context);
      navigator.pop();
      AppRoutes.openRoom(navigator.context, room.id);
    }
  }

  void _openCreated() {
    final room = _created;
    if (room == null) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    AppRoutes.openRoom(navigator.context, room.id);
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Kode disalin')));
  }

  Widget _form() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        TextField(
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Nama room',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _topic,
          decoration: InputDecoration(
            labelText: 'Topik',
            errorText: _topicError,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.public),
              label: Text('Publik'),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.lock_outline),
              label: Text('Privat'),
            ),
          ],
          selected: {_isPrivate},
          onSelectionChanged: (s) => setState(() => _isPrivate = s.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _isPrivate
              ? 'Hanya yang punya kode undangan yang bisa bergabung.'
              : 'Room tampil di Room global dan siapa saja bisa bergabung.',
          style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: _create, child: const Text('Buat room')),
      ],
    );
  }

  Widget _success(Room room) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Icon(Icons.check_circle, size: 48, color: AppColors.primary),
        const SizedBox(height: AppSpacing.md),
        Text(
          '${room.name} sudah dibuat',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Bagikan kode ini ke temanmu agar mereka bisa bergabung.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SelectableText(
                room.inviteCode,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                tooltip: 'Salin kode',
                icon: const Icon(Icons.copy, color: AppColors.primary),
                onPressed: () => _copyCode(room.inviteCode),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: _openCreated, child: const Text('Buka room')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final created = _created;
    return Scaffold(
      appBar: AppBar(title: const Text('Buat room')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: created == null ? _form() : _success(created),
        ),
      ),
    );
  }
}
