import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'otp_screen.dart';
import 'shell.dart';
import 'social_auth.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final phone = TextEditingController();
  final phoneSignIn = PhoneSignIn();
  bool busy = false;

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  void show(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void goHome() => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const MainShell()),
    (_) => false,
  );

  Future<void> sendCode() async {
    final digits = phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      show('Enter your 10-digit mobile number');
      return;
    }
    final full = '+91$digits';
    setState(() => busy = true);
    try {
      await phoneSignIn.send(full);
      if (!mounted) return;
      setState(() => busy = false);
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => OtpScreen(phone: full, signIn: phoneSignIn),
        ),
      );
      if (ok == true && mounted) goHome();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      show(authMessage(e));
    }
  }

  Future<void> google() async {
    setState(() => busy = true);
    try {
      await SocialAuth.google();
      if (!mounted) return;
      goHome();
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      show(authMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 24),
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          scheme.primaryContainer,
                          scheme.secondaryContainer,
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.card_giftcard,
                      size: 48,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Gift Shop',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Find the perfect gift for everyone you love',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'Mobile number',
                    prefixText: '+91  ',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: busy ? null : sendCode,
                  child: Text(busy ? 'Please wait...' : 'Send OTP'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or'),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : google,
                  icon: const Icon(Icons.account_circle_outlined),
                  label: const Text('Continue with Google'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                  child: const Text('Use email instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
