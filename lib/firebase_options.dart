import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Firebase configuration for the `aahwanam-40870` project.
///
/// Only web is configured so far. Running `flutterfire configure` regenerates
/// this file with the Android and iOS options included.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'Firebase is only configured for web. '
      'Run `flutterfire configure` to add this platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAVra5D9K7Oz4GupSxpj7zgzeUommMkO1E',
    authDomain: 'aahwanam-40870.firebaseapp.com',
    projectId: 'aahwanam-40870',
    storageBucket: 'aahwanam-40870.firebasestorage.app',
    messagingSenderId: '77590706543',
    appId: '1:77590706543:web:8291ff6b28b5176030d09a',
  );
}
