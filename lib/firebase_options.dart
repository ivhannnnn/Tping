import 'package:firebase_core/firebase_core.dart';

/// Firebase settings for the web version (Safari on iPhone, any browser).
///
/// Android doesn't use this: it reads android/app/google-services.json.
/// Values come from Firebase console → Project settings → Your apps →
/// "Tkeeping Web" → SDK setup and configuration → Config. They are public
/// identifiers, not secrets; access is controlled by firestore.rules.
class WebFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDPL0esbGLx9BTMrc_cSxEbigqYJJz2008',
    appId: '1:955177623708:web:a91d5dba4beef0dfd7cd59',
    messagingSenderId: '955177623708',
    projectId: 'tkeeping',
    authDomain: 'tkeeping.firebaseapp.com',
    storageBucket: 'tkeeping.firebasestorage.app',
  );

  static bool get isConfigured => !web.apiKey.startsWith('REPLACE_');
}
