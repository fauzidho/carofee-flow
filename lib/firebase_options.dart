// File generated manually from google-services.json
// Idealnya, jalankan: flutterfire configure untuk generate file ini otomatis.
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
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError('iOS belum dikonfigurasi.');
      case TargetPlatform.macOS:
        throw UnsupportedError('macOS belum dikonfigurasi.');
      case TargetPlatform.windows:
        throw UnsupportedError('Windows belum dikonfigurasi.');
      case TargetPlatform.linux:
        throw UnsupportedError('Linux belum dikonfigurasi.');
      default:
        throw UnsupportedError('Platform tidak didukung.');
    }
  }

  // Konfigurasi untuk Android (dari google-services.json)
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBruBCGsHcv4sTxY_DunHE3pgeWUFARntc',
    appId: '1:698742988500:android:2d2963bb28c40864082541',
    messagingSenderId: '698742988500',
    projectId: 'carofee-1a953',
    storageBucket: 'carofee-1a953.firebasestorage.app',
  );

  // Konfigurasi untuk Web
  // PENTING: Anda harus mendaftarkan Web App di Firebase Console terlebih dahulu:
  // 1. Buka https://console.firebase.google.com/project/carofee-1a953/settings/general
  // 2. Klik "Add app" > pilih icon Web (</>)
  // 3. Beri nama, lalu copy konfigurasi yang diberikan
  // 4. Ganti nilai-nilai di bawah ini dengan yang dari Firebase Console
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBYU8_kmJGNGTjD71RzxVApspIL6T2ogfc',
    appId: '1:698742988500:web:ab6d2f520a65bf88082541',
    messagingSenderId: '698742988500',
    projectId: 'carofee-1a953',
    storageBucket: 'carofee-1a953.firebasestorage.app',
    authDomain: 'carofee-1a953.firebaseapp.com',
    measurementId: 'G-5KN9V1SZGK',
  );
}
