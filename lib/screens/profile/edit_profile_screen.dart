import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../theme/app_theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _major;
  late final TextEditingController _bio;
  late final TextEditingController _interests;

  @override
  void initState() {
    super.initState();
    final u = context.read<Repository>().currentUser;
    _name = TextEditingController(text: u.name);
    _username = TextEditingController(text: u.username);
    _major = TextEditingController(text: u.major);
    _bio = TextEditingController(text: u.bio);
    _interests = TextEditingController(text: u.interests.join(', '));
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _major.dispose();
    _bio.dispose();
    _interests.dispose();
    super.dispose();
  }

  List<String> _parseInterests(String raw) {
    final seen = <String>{};
    final out = <String>[];
    for (final part in raw.split(',')) {
      final t = part.trim();
      if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(t);
    }
    return out;
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi.' : null;

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<Repository>().updateProfile(
          name: _name.text,
          username: _username.text,
          major: _major.text,
          bio: _bio.text,
          interests: _parseInterests(_interests.text),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.lg);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profil'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Simpan')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  validator: (v) => _required(v, 'Nama'),
                ),
                gap,
                TextFormField(
                  controller: _username,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixText: '@',
                  ),
                  validator: (v) {
                    final base = _required(v, 'Username');
                    if (base != null) return base;
                    final t = v!.trim().replaceFirst(RegExp(r'^@+'), '');
                    if (t.isEmpty) return 'Username wajib diisi.';
                    if (!RegExp(r'^[A-Za-z0-9_.]+$').hasMatch(t)) {
                      return 'Hanya huruf, angka, titik, dan garis bawah.';
                    }
                    return null;
                  },
                ),
                gap,
                TextFormField(
                  controller: _major,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Prodi'),
                ),
                gap,
                TextFormField(
                  controller: _bio,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    alignLabelWithHint: true,
                  ),
                ),
                gap,
                TextFormField(
                  controller: _interests,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Minat',
                    helperText: 'Pisahkan dengan koma',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(onPressed: _save, child: const Text('Simpan')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
