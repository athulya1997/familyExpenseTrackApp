import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

Future<String> saveAndShareBytesImpl({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String subject,
  required String text,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
      fileNameOverrides: [fileName],
      subject: subject,
      text: text,
      downloadFallbackEnabled: true,
    ),
  );
  return fileName;
}
