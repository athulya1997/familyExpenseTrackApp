import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

/// Firebase project configuration.
///
/// To connect a live Firebase project across multiple devices:
/// 1. Run `flutterfire configure --project=<your-firebase-project-id>`
///    OR replace the placeholder values below with your Firebase Console values
///    and place your `google-services.json` inside `android/app/`.
/// 2. When real credentials are provided below, [isConfigured] automatically
///    becomes `true` and the app switches to Firebase Auth + Cloud Firestore +
///    Firebase Storage. Until then, the app runs seamlessly on its full local
///    relational SQLite engine.
class DefaultFirebaseOptions {
  static const String _placeholderKey = 'REPLACE_WITH_YOUR_FIREBASE_API_KEY';

  static bool get isConfigured =>
      android.apiKey != _placeholderKey &&
      !android.projectId.startsWith('replace-with-');

  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _placeholderKey,
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'replace-with-family-expense-id',
    storageBucket: 'replace-with-family-expense-id.firebasestorage.app',
  );
}
