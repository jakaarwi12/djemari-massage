import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/login_screen.dart';
import 'screens/root_shell.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_bootstrap.dart';
import 'services/sync_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await FirebaseBootstrap.init();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.bg,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const DjemariApp());
}

class DjemariApp extends StatelessWidget {
  const DjemariApp({super.key});

  /// MaterialApp tunggal untuk semua keadaan. Provider AppState harus berada
  /// DI ATAS MaterialApp supaya halaman yang dibuka lewat Navigator (form
  /// catatan, kelola layanan) tetap bisa membaca data.
  Widget _app(Widget home) {
    return MaterialApp(
      title: 'Djemari Massage',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mode lokal: konfigurasi Firebase belum tersedia. Aplikasi tetap bisa
    // dipakai dan data lama tidak hilang.
    if (!FirebaseBootstrap.available) {
      return ChangeNotifierProvider<AppState>(
        create: (_) => AppState(uid: 'local')..init(),
        child: _app(const RootShell()),
      );
    }

    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _app(const SplashScreen());
        }

        final user = snapshot.data;
        if (user == null) {
          return _app(const LoginScreen());
        }

        return ChangeNotifierProvider<AppState>(
          key: ValueKey(user.uid),
          create: (_) => AppState(
            uid: user.uid,
            sync: SyncService(uid: user.uid),
          )..init(),
          child: _app(const RootShell()),
        );
      },
    );
  }
}
