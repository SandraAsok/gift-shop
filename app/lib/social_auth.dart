import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'api.dart';

String authMessage(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Enter a valid phone number';
      case 'invalid-verification-code':
        return 'Wrong code. Try again.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'canceled':
        return 'Sign-in cancelled';
      case 'popup-blocked':
        return 'Allow pop-ups for this site and try again';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase';
      case 'billing-not-enabled':
        return 'Real SMS needs billing. Use your Firebase test number.';
      default:
        return e.message ?? 'Sign-in failed';
    }
  }
  return '$e';
}

class SocialAuth {
  static Future<void> google() async {
    final provider = GoogleAuthProvider()..addScope('email');
    final auth = FirebaseAuth.instance;
    final cred = kIsWeb
        ? await auth.signInWithPopup(provider)
        : await auth.signInWithProvider(provider);
    await finish(cred.user);
  }

  static Future<void> finish(User? user) async {
    if (user == null) throw 'Sign-in failed';
    final token = await user.getIdToken();
    if (token == null) throw 'Sign-in failed';
    await Api.firebaseLogin(token, name: user.displayName);
  }
}

class PhoneSignIn {
  ConfirmationResult? _web;
  String? _verificationId;
  int? _resendToken;

  Future<void> send(String phone) async {
    final auth = FirebaseAuth.instance;
    if (kIsWeb) {
      _web = await auth.signInWithPhoneNumber(phone);
      return;
    }
    final done = Completer<void>();
    await auth.verifyPhoneNumber(
      phoneNumber: phone,
      forceResendingToken: _resendToken,
      verificationCompleted: (_) {},
      verificationFailed: (e) {
        if (!done.isCompleted) done.completeError(e);
      },
      codeSent: (id, token) {
        _verificationId = id;
        _resendToken = token;
        if (!done.isCompleted) done.complete();
      },
      codeAutoRetrievalTimeout: (id) => _verificationId ??= id,
    );
    await done.future;
  }

  Future<void> confirm(String code) async {
    final UserCredential cred;
    if (kIsWeb) {
      final r = _web;
      if (r == null) throw 'Request a new code';
      cred = await r.confirm(code);
    } else {
      final id = _verificationId;
      if (id == null) throw 'Request a new code';
      cred = await FirebaseAuth.instance.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    }
    await SocialAuth.finish(cred.user);
  }
}
