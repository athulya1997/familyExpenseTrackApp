import 'receipt_storage_io.dart'
    if (dart.library.js_interop) 'receipt_storage_web.dart' as impl;

class ReceiptStorageService {
  ReceiptStorageService._();

  static Future<String> saveReceipt({
    required String sourcePath,
    required String familyId,
    required String expenseId,
    required bool useFirebaseStorage,
  }) {
    return impl.saveReceiptImpl(
      sourcePath: sourcePath,
      familyId: familyId,
      expenseId: expenseId,
      useFirebaseStorage: useFirebaseStorage,
    );
  }
}
