import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class MigrationNote {
  const MigrationNote(this.text, this.attachment);

  final String text;
  final Uint8List attachment;

  Uint8List encode() {
    final metadata = utf8.encode(jsonEncode({'version': 1, 'text': text}));
    return ZipEncoder().encodeBytes(
      Archive()
        ..addFile(ArchiveFile.bytes('note.json', metadata))
        ..addFile(ArchiveFile.bytes('attachment.jpg', attachment)),
    );
  }

  static MigrationNote decode(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final note = archive.findFile('note.json');
    final attachment = archive.findFile('attachment.jpg');
    if (note == null ||
        !note.isFile ||
        attachment == null ||
        !attachment.isFile) {
      throw const FormatException('The note or attachment is missing.');
    }

    final Object? metadata = jsonDecode(utf8.decode(note.content));
    if (metadata case {'version': 1, 'text': final String text}) {
      final image = attachment.content;
      if (image.length > 4 &&
          image[0] == 0xff &&
          image[1] == 0xd8 &&
          image[image.length - 2] == 0xff &&
          image.last == 0xd9) {
        return MigrationNote(text, image);
      }
    }
    throw const FormatException('The note or attachment format is invalid.');
  }
}
