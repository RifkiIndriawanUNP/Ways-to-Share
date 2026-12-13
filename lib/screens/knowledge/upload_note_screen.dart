import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repository.dart';
import '../../models/note.dart';
import '../../services/document_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loading_indicator.dart';

class UploadNoteScreen extends StatefulWidget {
  const UploadNoteScreen({super.key});

  @override
  State<UploadNoteScreen> createState() => _UploadNoteScreenState();
}

class _UploadNoteScreenState extends State<UploadNoteScreen> {
  final _title = TextEditingController();
  final _course = TextEditingController();
  final _text = TextEditingController();
  NoteType _type = NoteType.pdf;
  Uint8List? _file;
  String _fileName = '', _extracted = '';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _course.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final docs = context.read<DocumentService>();
    final pdf = _type == NoteType.pdf;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: pdf ? ['pdf'] : ['pptx', 'ppt']);
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final text =
          pdf ? await docs.extractPdfText(bytes) : docs.extractPptxText(bytes);
      if (!mounted) return;
      _file = bytes;
      _fileName = files.first.name;
      _extracted = text;
    } on DocumentException catch (e) {
      _clearFile();
      _error = e.message;
    } catch (_) {
      _clearFile();
      _error = 'File tidak bisa dibaca. Coba pilih lagi.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clearFile() {
    _file = null;
    _fileName = '';
    _extracted = '';
  }

  void _submit() {
    final content = _type == NoteType.text ? _text.text.trim() : _extracted;
    if (_title.text.trim().isEmpty ||
        _course.text.trim().isEmpty ||
        content.isEmpty) {
      setState(() => _error = 'Isi judul, mata kuliah, dan materinya dulu.');
      return;
    }
    context.read<Repository>().addNote(
          title: _title.text,
          course: _course.text,
          type: _type,
          content: content,
          fileBytes: _type == NoteType.text ? null : _file,
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return Scaffold(
      appBar: AppBar(title: const Text('Unggah materi')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxWidth),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              TextField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Judul')),
              gap,
              TextField(
                  controller: _course,
                  decoration: const InputDecoration(labelText: 'Mata kuliah')),
              gap,
              SegmentedButton<NoteType>(
                segments: const [
                  ButtonSegment(value: NoteType.pdf, label: Text('PDF')),
                  ButtonSegment(value: NoteType.ppt, label: Text('PPTX')),
                  ButtonSegment(value: NoteType.text, label: Text('Teks')),
                ],
                selected: {_type},
                onSelectionChanged: _busy
                    ? null
                    : (s) => setState(() {
                          _type = s.first;
                          _error = null;
                          _clearFile();
                        }),
              ),
              gap,
              if (_type == NoteType.text)
                TextField(
                  controller: _text,
                  minLines: 6,
                  maxLines: 14,
                  decoration:
                      const InputDecoration(hintText: 'Tempel teks materi di sini'),
                )
              else
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickFile,
                  icon: const Icon(Icons.attach_file),
                  label: Text(_fileName.isEmpty ? 'Pilih file' : _fileName),
                ),
              if (_busy) const LoadingIndicator(label: 'Membaca file'),
              if (_error != null) ...[
                gap,
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              gap,
              FilledButton(
                  onPressed: _busy ? null : _submit, child: const Text('Unggah')),
            ],
          ),
        ),
      ),
    );
  }
}
