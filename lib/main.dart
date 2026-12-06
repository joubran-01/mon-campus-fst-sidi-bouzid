import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'auth_gate.dart';
import 'config/auth_config.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  if (AuthConfig.firebaseConfigured) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AuthConfig.firebaseApiKey,
        appId: AuthConfig.firebaseAppId,
        messagingSenderId: AuthConfig.firebaseMessagingSenderId,
        projectId: AuthConfig.firebaseProjectId,
        storageBucket: AuthConfig.firebaseStorageBucket,
      ),
    );
  }
  runApp(const MonCampusApp());
}

class MonCampusApp extends StatelessWidget {
  const MonCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mon Campus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
