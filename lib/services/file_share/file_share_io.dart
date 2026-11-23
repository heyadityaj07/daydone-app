import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareBytes({
  required Uint8List bytes,
  required String filename,
  String? mimeType,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(bytes, flush: true);

  try {
    String? result = await FilePicker.platform.saveFile(
      fileName: filename,
      type: FileType.custom,
      allowedExtensions: [filename.split('.').last],
      bytes: bytes,
    );
    
    if (result != null) {
      // Success snackbar could be shown here if context was available
    }
  } catch (e) {
    // Fallback to sharing if save fails
    await Share.shareXFiles([
      XFile(file.path, mimeType: mimeType),
    ], subject: filename);
  }
}
