import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'core/performance/image_cache_config.dart';

/// Minggu 11 - Performance Optimization: Optimasi Performa Aplikasi Catatan Saya
/// (melanjutkan Catatan Saya AI Minggu 10).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureImageCache();

  // Mode otomatisasi dokumentasi: `?semantics=true` mengaktifkan accessibility
  // tree Flutter web agar tool capture (Playwright) bisa membaca & menekan UI.
  if (Uri.base.queryParameters['semantics'] == 'true') {
    SemanticsBinding.instance.ensureSemantics();
  }

  runApp(const ProviderScope(child: Week10AiNotesApp()));
}

class Week10AiNotesApp extends ConsumerWidget {
  const Week10AiNotesApp({super.key});

  static const _seed = Color(0xFF1F6F78);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Catatan Saya - Minggu 13',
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
