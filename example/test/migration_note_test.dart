import 'dart:io';
import 'dart:typed_data';

import 'package:app_data_migration_example/migration_note.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips UTF-8 text and the actual JPEG fixture', () async {
    final image = await File('assets/sample.jpg').readAsBytes();
    final original = MigrationNote('Моя заметка 🌿', image);

    final restored = MigrationNote.decode(original.encode());

    expect(restored.text, original.text);
    expect(restored.attachment, image);
  });

  test('rejects an incomplete snapshot and corrupt data', () {
    final incomplete = ZipEncoder().encodeBytes(Archive());
    expect(() => MigrationNote.decode(incomplete), throwsFormatException);
    expect(
      () => MigrationNote.decode(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<Exception>()),
    );
  });
}
