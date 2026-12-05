import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Kesalahan login yang pesannya aman ditampilkan ke pengguna.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Login dengan Google dan email/password.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  /// OAuth Web Client dari project Firebase `djemari-63891`.
  /// Client ID OAuth memang publik, bukan rahasia.
  static const String webClientId =
      '31783742820-i9c1rlm6h5635as71rbt8ov6i2g93uoe.apps.googleusercontent.com';

  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } catch (_) {
      return Stream<User?>.empty();
    }
  }

  GoogleSignIn _googleSignIn() => GoogleSignIn(serverClientId: webClientId);

  Future<UserCredential> signInWithGoogle() async {
    try {
      final google = _googleSignIn();
      final account = await google.signIn();
      if (account == null) {
        throw const AuthFailure('Login Google dibatalkan.');
      }

      final authentication = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: authentication.accessToken,
        idToken: authentication.idToken,
      );
      return await _auth.signInWithCredential(credential);
    } on AuthFailure {
      rethrow;
    } on PlatformException catch (error) {
      throw AuthFailure(_googleMessage(error));
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    } catch (error) {
      throw AuthFailure(_googleMessage(error));
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    }
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final displayName = name.trim();
      if (displayName.isNotEmpty) {
        await credential.user?.updateDisplayName(displayName);
        await credential.user?.reload();
      }
      return credential;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_message(error));
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn().signOut();
    } catch (_) {
      // Abaikan: sesi Firebase tetap diakhiri di bawah.
    }
    await _auth.signOut();
  }

  String _message(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'user-not-found':
        return 'Akun tidak ditemukan. Silakan daftar dulu.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Password minimal 6 karakter.';
      case 'operation-not-allowed':
        return 'Metode login ini belum diaktifkan di Firebase Console.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode login lain.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Login gagal. Coba lagi.';
    }
  }

  String _googleMessage(Object error) {
    final text = error.toString();
    if (error is PlatformException && error.code == 'network_error') {
      return 'Tidak ada koneksi internet. Coba lagi.';
    }
    if (text.contains('ApiException: 10') || text.contains('DEVELOPER_ERROR')) {
      return 'Login Google belum siap. SHA-1 aplikasi belum terdaftar di '
          'Firebase Console project djemari-63891.';
    }
    if (text.contains('ApiException: 12501') ||
        text.contains('SIGN_IN_CANCELLED')) {
      return 'Login Google dibatalkan.';
    }
    if (text.contains('ApiException: 12500')) {
      return 'Login Google gagal. Pastikan Google Sign-In aktif di Firebase.';
    }
    return 'Login Google gagal. Coba lagi.';
  }
}
