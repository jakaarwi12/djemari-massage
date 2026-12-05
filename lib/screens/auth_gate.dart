import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/firebase_bootstrap.dart';
import '../services/sync_service.dart';
import 'login_screen.dart';
import 'root_shell.dart';
import 'splash_screen.dart';

/// Menentukan tampilan awal: splash, login, atau aplikasi utama.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (!FirebaseBootstrap.available) {
      return const _LocalModeGate();
    }

    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        return ChangeNotifierProvider<AppState>(
          key: ValueKey(user.uid),
          create: (_) => AppState(
            uid: user.uid,
            sync: SyncService(uid: user.uid),
          )..init(),
          child: const RootShell(),
        );
      },
    );
  }
}

/// Dipakai hanya kalau konfigurasi Firebase belum tersedia, supaya aplikasi
/// tetap bisa dibuka dan data lama tidak hilang.
class _LocalModeGate extends StatelessWidget {
  const _LocalModeGate();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => AppState(uid: 'local')..init(),
      child: const RootShell(),
    );
  }
}
