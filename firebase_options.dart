// Pre-configured for Firebase project: exalted-bay-1n2tx
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return web;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCFofPCzYMwiffuw_pshjFTG3MlFgTB4hY',
    appId: '1:1037399076939:web:d5909ae9469db46dc9ddce',
    messagingSenderId: '1037399076939',
    projectId: 'exalted-bay-1n2tx',
    authDomain: 'exalted-bay-1n2tx.firebaseapp.com',
    storageBucket: 'exalted-bay-1n2tx.firebasestorage.app',
  );
}
