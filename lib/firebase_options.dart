import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyATDTNLHXlghd-n6XcVKwBLftOocxKHj2o',
    appId: '1:652276174502:android:892b4ab02151ef6478ae67',
    messagingSenderId: '652276174502',
    projectId: 'task-manager-app-c1ba3',
    storageBucket: 'task-manager-app-c1ba3.firebasestorage.app',
  );
}
