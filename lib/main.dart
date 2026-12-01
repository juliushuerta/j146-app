import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'data/push.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'theme.dart';
import 'widgets/session_guard.dart';
import 'widgets/splash.dart';

final _navigatorKey = GlobalKey<NavigatorState>();
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  // The native splash (same logo and color) stays up until the first frame.
  WidgetsFlutterBinding.ensureInitialized();
  Object? setupError;
  Future<void>? signedOut;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    await Push.init(_messengerKey);
    // Every fresh start of the app begins at the login screen.
    await FirebaseAuth.instance.signOut();
    signedOut = FirebaseAuth.instance.authStateChanges().first;
  } catch (e) {
    setupError = e;
  }
  runApp(J146App(setupError: setupError, ready: signedOut));
}

class J146App extends StatelessWidget {
  const J146App({super.key, this.setupError, this.ready});

  final Object? setupError;
  final Future<void>? ready;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'J146',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      builder: (context, child) {
        Widget app = SplashGate(ready: ready, child: child ?? const SizedBox());
        if (setupError == null) {
          app = SessionGuard(
            navigatorKey: _navigatorKey,
            messengerKey: _messengerKey,
            child: app,
          );
        }
        return app;
      },
      home: setupError == null
          ? const AuthGate()
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('$setupError', textAlign: TextAlign.center),
                ),
              ),
            ),
    );
  }
}
