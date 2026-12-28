import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'theme/takoq_theme.dart';
import 'widgets/takoq_app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  const appCheckToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');
  await FirebaseAppCheck.instance.activate(
    providerAndroid: appCheckToken.isEmpty
        ? const AndroidPlayIntegrityProvider()
        : const AndroidDebugProvider(debugToken: appCheckToken),
    providerWeb: WebDebugProvider(
      debugToken: appCheckToken.isEmpty ? null : appCheckToken,
    ),
  );

  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }

  runApp(const ProviderScope(child: TakoQApp()));
}

class TakoQApp extends StatelessWidget {
  const TakoQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TakoQ',
      debugShowCheckedModeBanner: false,
      theme: buildTakoQTheme(),
      home: const TakoQAppShell(),
    );
  }
}
