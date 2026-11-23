import 'dart:html' as html;
import 'dart:typed_data';

Future<void> shareBytes({
  required Uint8List bytes,
  required String filename,
  String? mimeType,
}) async {
  final blob = html.Blob(<dynamic>[bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..click();
  html.Url.revokeObjectUrl(url);
}

