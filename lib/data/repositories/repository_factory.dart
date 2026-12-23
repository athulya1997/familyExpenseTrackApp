import 'package:flutter/foundation.dart' show kIsWeb;

import '../../firebase_options.dart';
import 'app_repository.dart';
import 'firebase_app_repository.dart';
import 'local_app_repository.dart';
import 'web_app_repository.dart';

class RepositoryFactory {
  RepositoryFactory._();

  static AppRepository create() {
    if (DefaultFirebaseOptions.isConfigured) {
      return FirebaseAppRepository();
    }
    if (kIsWeb) {
      return WebAppRepository();
    }
    return LocalAppRepository();
  }
}
