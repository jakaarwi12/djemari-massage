import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Menyiapkan Firebase sekali saat aplikasi dibuka.
///
/// Kalau `google-services.json` belum dipasang, aplikasi tetap bisa dibuka
/// dalam mode lokal supaya tidak crash. Login cloud otomatis aktif setelah
/// konfigurasi Firebase tersedia.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _available = false;
  static String? _error;

  static bool get available => _available;
  static String? get error => _error;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _available = true;
      _error = null;
    } catch (error, stack) {
      _available = false;
      _error = error.toString();
      debugPrint('⚠️ Firebase belum aktif: $error\n$stack');
    }
  }
}
