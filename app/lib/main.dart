import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'firebase_options.dart';
import 'shell.dart';
import 'theme.dart';
import 'welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MaterialApp(
      title: 'Gift Shop',
      theme: appTheme,
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    ),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: Api.hasToken(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snap.data! ? const MainShell() : const WelcomeScreen();
      },
    );
  }
}
