import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'core/performance/image_cache_config.dart';
import 'core/security/app_logger.dart';

/// Minggu 15 - Secure Mobile Development: Hardening aplikasi Catatan Saya (`1.3.0+4`)
/// dengan secure storage, validasi TLS, privacy/redaksi log, dan hardening build.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureImageCache();

  await _initializeFirebaseMonitoring();

  // Mode otomatisasi dokumentasi: `?semantics=true` mengaktifkan accessibility
  // tree Flutter web agar tool capture (Playwright) bisa membaca & menekan UI.
  if (Uri.base.queryParameters['semantics'] == 'true') {
    SemanticsBinding.instance.ensureSemantics();
  }

  runApp(const ProviderScope(child: Week10AiNotesApp()));
}

Future<void> _initializeFirebaseMonitoring() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    if (!kIsWeb && Firebase.apps.isNotEmpty) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (error) {
    // Jika `google-services.json` / `firebase_options.dart` belum tersedia
    // (mis. environment uji offline), aplikasi tetap berjalan dalam mode lokal.
    AppLogger.log(
      'Firebase belum terkonfigurasi pada build ini (${error.runtimeType})',
    );
  }
}

class Week10AiNotesApp extends ConsumerWidget {
  const Week10AiNotesApp({super.key});

  static const _seed = Color(0xFF1F6F78);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Catatan Saya - Minggu 15',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        scaffoldBackgroundColor: const Color(0xFFF5FAF8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD6E5E0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD6E5E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _seed, width: 1.6),
          ),
        ),
      ),
      routerConfig: router,
    );
  }
}
