// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError('Linux not configured.');
      default:
        throw UnsupportedError('Unsupported platform.');
    }
  }

  // ── Android — matches your google-services.json ──
  static const FirebaseOptions android = FirebaseOptions(
    apiKey:            'AIzaSyAF7l3Fqh8Q3OjMkjUcovol5-MDZLU85GA',
    appId:             '1:879601340530:android:f53542d5e3f924b4df32eb',
    messagingSenderId: '879601340530',
    projectId:         'nec-edufest',
    storageBucket:     'nec-edufest.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey:            'AIzaSyAF7l3Fqh8Q3OjMkjUcovol5-MDZLU85GA',
    appId:             '1:879601340530:web:REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: '879601340530',
    projectId:         'nec-edufest',
    authDomain:        'nec-edufest.firebaseapp.com',
    storageBucket:     'nec-edufest.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey:            'AIzaSyAF7l3Fqh8Q3OjMkjUcovol5-MDZLU85GA',
    appId:             '1:879601340530:ios:REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: '879601340530',
    projectId:         'nec-edufest',
    storageBucket:     'nec-edufest.firebasestorage.app',
    iosBundleId:       'com.example.edufest',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey:            'AIzaSyAF7l3Fqh8Q3OjMkjUcovol5-MDZLU85GA',
    appId:             '1:879601340530:ios:REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: '879601340530',
    projectId:         'nec-edufest',
    storageBucket:     'nec-edufest.firebasestorage.app',
    iosBundleId:       'com.example.edufest',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey:            'AIzaSyAF7l3Fqh8Q3OjMkjUcovol5-MDZLU85GA',
    appId:             '1:879601340530:web:REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: '879601340530',
    projectId:         'nec-edufest',
    authDomain:        'nec-edufest.firebaseapp.com',
    storageBucket:     'nec-edufest.firebasestorage.app',
  );
}