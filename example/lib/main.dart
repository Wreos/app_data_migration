import 'dart:ui' as ui;

import 'package:app_data_migration/app_data_migration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'migration_note.dart';

void main() => runApp(const MigrationDemo());

class MigrationDemo extends StatelessWidget {
  const MigrationDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Migration demo',
      theme: ThemeData(colorSchemeSeed: const Color(0xff287259)),
      home: const NotePage(),
    );
  }
}

class NotePage extends StatefulWidget {
  const NotePage({super.key});

  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  final _migration = const AppDataMigration();
  final _editor = TextEditingController(text: 'A note for my new phone');
  MigrationNote? _note;
  bool _imported = false;
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final staged = await _migration.preparedExport();
      final file = staged ?? await _migration.receivedImport();
      if (file == null) return;
      final payload = await file.readAsBytes();
      final note = MigrationNote.decode(payload);
      final codec = await ui.instantiateImageCodec(note.attachment);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (staged == null) await _migration.stageExport(payload);
      if (!mounted) return;
      _editor.text = note.text;
      setState(() {
        _note = note;
        _imported = staged == null;
      });
    } on Exception {
      if (mounted) {
        setState(() => _error = 'Could not read the note and its attachment.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final text = _editor.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Enter a note.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final asset = await rootBundle.load('assets/sample.jpg');
      final note = MigrationNote(
        text,
        asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
      );
      await _migration.stageExport(note.encode());
      if (mounted) {
        setState(() {
          _note = note;
          _imported = false;
        });
      }
    } on Exception {
      if (mounted) setState(() => _error = 'Could not save the note.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = _note;
    return Scaffold(
      appBar: AppBar(title: const Text('Migration demo')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextField(
                  controller: _editor,
                  enabled: !_busy,
                  decoration: const InputDecoration(labelText: 'Note'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: const Text('Save note with attachment'),
                ),
                if (_busy) const LinearProgressIndicator(),
                if (_error case final error?) Text(error),
                if (note != null) ...[
                  const SizedBox(height: 24),
                  Text(
                    _imported ? 'Imported note' : 'Ready for transfer',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(note.text),
                  const SizedBox(height: 12),
                  Image.memory(
                    note.attachment,
                    semanticLabel: 'Note attachment',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
