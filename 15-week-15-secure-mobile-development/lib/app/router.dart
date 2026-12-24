import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/ai/presentation/pages/chat_screen.dart';
import '../features/gallery/presentation/pages/gallery_page.dart';
import '../features/monitoring/presentation/pages/beta_monitoring_page.dart';
import '../features/notes/presentation/pages/note_detail_page.dart';
import '../features/notes/presentation/pages/notes_page.dart';
import '../features/performance/presentation/pages/perf_lab_page.dart';
import '../features/security/presentation/pages/security_center_page.dart';

/// Rute aplikasi: daftar catatan (`/`), detail (`/note/:id`), asisten AI
/// (`/ai`), galeri referensi (`/gallery`), Perf Lab (`/perf`), dan
/// Beta Monitoring (`/monitoring`).
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const NotesPage()),
      GoRoute(
        path: '/note/:id',
        builder: (context, state) => NoteDetailPage(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      GoRoute(path: '/ai', builder: (context, state) => const ChatScreen()),
      GoRoute(
        path: '/gallery',
        builder: (context, state) => const GalleryPage(),
      ),
      GoRoute(path: '/perf', builder: (context, state) => const PerfLabPage()),
      GoRoute(
        path: '/monitoring',
        builder: (context, state) => const BetaMonitoringPage(),
      ),
      GoRoute(
        path: '/security',
        builder: (context, state) => const SecurityCenterPage(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
