import 'dart:typed_data';

Future<void> shareBytes({
  required Uint8List bytes,
  required String filename,
  String? mimeType,
}) {
  throw UnsupportedError('File sharing is not supported on this platform.');
}

