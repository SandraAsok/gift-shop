import 'dart:async';
import 'package:flutter/material.dart';
import 'social_auth.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  final PhoneSignIn signIn;
  const OtpScreen({super.key, required this.phone, required this.signIn});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final code = TextEditingController();
  bool busy = false;
  int seconds = 30;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  @override
  void dispose() {
    timer?.cancel();
    code.dispose();
    super.dispose();
  }

  void startTimer() {
    timer?.cancel();
    seconds = 30;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => seconds--);
      if (seconds <= 0) t.cancel();
    });
  }

  void show(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> verify() async {
    final c = code.text.trim();
    if (c.length != 6) {
      show('Enter the 6-digit code');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.signIn.confirm(c);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      show(authMessage(e));
    }
  }

  Future<void> resend() async {
    setState(() => busy = true);
    try {
      await widget.signIn.send(widget.phone);
      if (!mounted) return;
      startTimer();
      show('Code sent');
    } catch (e) {
      if (mounted) show(authMessage(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your number')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Enter the 6-digit code for ${widget.phone}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
                decoration: const InputDecoration(counterText: ''),
                onSubmitted: (_) => verify(),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : verify,
                child: Text(busy ? 'Please wait...' : 'Verify'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: (busy || seconds > 0) ? null : resend,
                child: Text(
                  seconds > 0 ? 'Resend code in ${seconds}s' : 'Resend code',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
