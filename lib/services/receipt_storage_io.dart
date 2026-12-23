import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> saveReceiptImpl({
  required String sourcePath,
  required String familyId,
  required String expenseId,
  required bool useFirebaseStorage,
}) async {
  final sourceFile = File(sourcePath);
  if (!await sourceFile.exists()) {
    return sourcePath;
  }

  if (useFirebaseStorage) {
    final ext =
        p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final ref = FirebaseStorage.instance
        .ref()
        .child('receipts/$familyId/$expenseId/receipt$ext');
    await ref.putFile(sourceFile);
    return await ref.getDownloadURL();
  }

  final appDir = await getApplicationDocumentsDirectory();
  final receiptDir = Directory(p.join(appDir.path, 'receipts', familyId));
  if (!await receiptDir.exists()) {
    await receiptDir.create(recursive: true);
  }
  final ext =
      p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
  final destPath = p.join(receiptDir.path, '$expenseId$ext');
  final copied = await sourceFile.copy(destPath);
  return copied.path;
}
