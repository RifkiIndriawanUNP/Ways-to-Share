import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../data/repository.dart';
import '../../theme/app_theme.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _images = <Uint8List>[];
  String _category = AppConstants.categories.first;
  String _major = '';

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    for (final f in files.take(AppConstants.maxPostImages - _images.length)) {
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      setState(() => _images.add(bytes));
    }
  }

  void _publish() {
    if (!_form.currentState!.validate()) return;
    context.read<Repository>().createPost(
          title: _title.text,
          caption: _body.text,
          category: _category,
          majorTag: _major,
          images: _images,
        );
    Navigator.pop(context);
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<Repository>();
    final majors = {...repo.postMajors, repo.currentUser.major}
      ..removeWhere((m) => m.isEmpty);
    const gap = SizedBox(height: AppSpacing.md);

    return Scaffold(
      appBar: AppBar(title: const Text('Buat post')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _title,
                    validator: _required,
                    decoration: const InputDecoration(labelText: 'Judul'),
                  ),
                  gap,
                  TextFormField(
                    controller: _body,
                    validator: _required,
                    minLines: 4,
                    maxLines: 8,
                    decoration: const InputDecoration(labelText: 'Isi'),
                  ),
                  gap,
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      for (final c in AppConstants.categories)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => _category = v!,
                  ),
                  gap,
                  DropdownButtonFormField<String>(
                    initialValue: _major,
                    decoration: const InputDecoration(labelText: 'Prodi'),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Tanpa prodi')),
                      for (final m in majors)
                        DropdownMenuItem(value: m, child: Text(m)),
                    ],
                    onChanged: (v) => _major = v!,
                  ),
                  gap,
                  Wrap(spacing: AppSpacing.sm, children: [
                    for (var i = 0; i < _images.length; i++)
                      InputChip(
                        avatar: Image.memory(_images[i]),
                        label: Text('Gambar ${i + 1}'),
                        onDeleted: () => setState(() => _images.removeAt(i)),
                      ),
                  ]),
                  OutlinedButton.icon(
                    onPressed: _images.length < AppConstants.maxPostImages
                        ? _pick
                        : null,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                        'Pilih gambar (${_images.length}/${AppConstants.maxPostImages})'),
                  ),
                  gap,
                  FilledButton(
                      onPressed: _publish, child: const Text('Terbitkan')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
