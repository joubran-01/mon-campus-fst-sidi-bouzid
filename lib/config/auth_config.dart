class AuthConfig {
  /// ===== OFFICIAL MODE (Firebase Auth - FREE, no credit card) =====
  /// 1) Create a project at https://console.firebase.google.com
  /// 2) Build > Authentication > Get started > Sign-in method > enable Email/Password
  /// 3) Build > Firestore Database > Create database (test mode is ok to start)
  /// 4) Project Settings (gear) > General > Your apps > add Web app (or Android)
  ///    then copy the values below (apiKey, appId, messagingSenderId, projectId)
  /// 5) Set useOfficialAuth = true
  ///
  /// OFFICIAL MODE gives you:
  /// - real verification LINK sent to email (user clicks the link)
  /// - account stored on Firebase server (works on another phone)
  /// - no credit card needed (Spark plan)
  static const bool useOfficialAuth = true; // <- OFFICIEL ACTIVE

  static const String firebaseApiKey = 'AIzaSyDgXT_nZEfZc-NYMVGKkZl_avQc2J2StzE';
  static const String firebaseAppId = '1:280057321619:web:d70d630dd3bee478dc5566';
  static const String firebaseMessagingSenderId = '280057321619';
  static const String firebaseProjectId = 'mon-campus-fst-12345';
  static const String firebaseStorageBucket = 'mon-campus-fst-12345.firebasestorage.app';

  /// DEMO MODE (works now, no server): when useOfficialAuth is false.
  /// - verification code is generated locally and shown on screen (no real email sent)
  /// - account is stored on this phone only (local storage)
  static const bool demoShowCode = true;

  /// If true, a verified account is locked to the first device that logs in.
  /// Set to false to allow the same account on another phone.
  static const bool bindToSingleDevice = false;

  static const int codeLength = 6;
  static const int codeExpiryMinutes = 10;
  static const int resendCooldownSeconds = 45;

  static bool get firebaseConfigured =>
      useOfficialAuth &&
      firebaseApiKey.isNotEmpty &&
      !firebaseApiKey.startsWith('YOUR_') &&
      firebaseAppId.isNotEmpty &&
      !firebaseAppId.startsWith('YOUR_') &&
      firebaseProjectId.isNotEmpty &&
      !firebaseProjectId.startsWith('YOUR_') &&
      firebaseMessagingSenderId.isNotEmpty &&
      !firebaseMessagingSenderId.startsWith('YOUR_');
}
