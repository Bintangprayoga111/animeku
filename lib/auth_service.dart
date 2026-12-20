import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static bool _isGoogleInitialized = false;

  // 1. Create Account (Daftar Email & Password)
  static Future<Map<String, dynamic>> register(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return {'success': true, 'user': credential.user?.email};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Pendaftaran gagal'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // 2. Login Email & Password
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return {'success': true, 'user': credential.user?.email};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Email atau password salah'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // 3. Gateway Google Sign-In (Mendukung Web Chrome & Android)
  static Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Khusus Chrome/Web: langsung buka jendela popup Google lewat Firebase
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        final userCredential = await _auth.signInWithPopup(googleProvider);
        return {'success': true, 'user': userCredential.user?.email};
      } else {
        // Khusus Android/iOS: inisialisasi sekali saja
        if (!_isGoogleInitialized) {
          await GoogleSignIn.instance.initialize();
          _isGoogleInitialized = true;
        }
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleAuth = googleUser.authentication;

        final AuthCredential credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        final userCredential = await _auth.signInWithCredential(credential);
        return {'success': true, 'user': userCredential.user?.email};
      }
    } catch (e) {
      return {'success': false, 'message': 'Gagal login Google: $e'};
    }
  }
}
Future<void> updateNickname(String nickname) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    await user.updateDisplayName(nickname.trim());
    await user.reload();
  }
}
