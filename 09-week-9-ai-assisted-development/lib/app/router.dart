import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/notes/presentation/pages/note_detail_page.dart';
import '../features/notes/presentation/pages/notes_page.dart';

/// Rute aplikasi: daftar catatan (`/`) dan detail (`/note/:id`).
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
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
