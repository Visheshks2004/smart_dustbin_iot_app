// firebase_options.dart
// Simplified version (Android only)
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBJxwHNbOHu3aPbYZQPMDBbDk0tag258Ls',
    appId: '1:810951208195:android:feb0000fdb1046b336cd36',
    messagingSenderId: '810951208195',
    projectId: 'smart-dustbin-71083',
    databaseURL: 'https://smart-dustbin-71083-default-rtdb.asia-southeast1.firebasedatabase.app/',
    storageBucket: 'smart-dustbin-71083.firebasestorage.app',
  );

  // ✅ Return android options directly since you're using only Android
  static FirebaseOptions get currentPlatform => android;
}
