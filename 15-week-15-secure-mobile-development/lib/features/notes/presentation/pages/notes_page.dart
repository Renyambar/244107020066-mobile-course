import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/dependencies.dart';
import '../../domain/entities/note.dart';
import '../providers/notes_providers.dart';
import '../widgets/note_form_dialog.dart';
import '../widgets/note_search_bar.dart';
import '../widgets/note_tile.dart';
import '../widgets/search_empty_state.dart';

/// Halaman utama: daftar catatan + pencarian judul (real-time) + empty state.
///
/// Seluruh aturan filter berada di `SearchNotes` (domain). Halaman ini hanya
/// mengirim query ke provider dan merender state yang sudah difilter.
class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key});

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  static const int _pageSize = 15;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _visibleLimit = _pageSize;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final totalVisible = ref.read(visibleNotesProvider).value?.length ?? 0;
      if (_visibleLimit < totalVisible) {
        setState(() {
          _visibleLimit += _pageSize;
        });
      }
    }
  }

  void _onQueryChanged(String value) {
    ref.read(searchQueryProvider.notifier).setQuery(value);
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).clear();
    FocusScope.of(context).unfocus();
  }

  Future<void> _openAddDialog() async {
    final draft = await NoteFormDialog.show(context);
    if (draft == null) return;
    await ref
        .read(notesProvider.notifier)
        .addNote(title: draft.title, body: draft.body);
  }

  Future<void> _confirmDelete(Note note) async {
    final id = note.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${note.title}" akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(notesProvider.notifier).deleteNote(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.read(perfMetricsProvider).recordRebuild('NotesPage');
    final totalCount = ref.watch(
      notesProvider.select((async) => async.value?.length ?? 0),
    );
    final hasNotes = ref.watch(
      notesProvider.select(
        (async) => (async.value ?? const <Note>[]).isNotEmpty,
      ),
    );
    final visibleAsync = ref.watch(visibleNotesProvider);
    final query = ref.watch(searchQueryProvider);
    final visibleNotes = visibleAsync.value ?? const <Note>[];
    final hasQuery = ref.watch(searchNotesProvider).hasActiveQuery(query);

    return Scaffold(
      appBar: _NotesAppBar(total: totalCount),
      body: Column(
        children: [
          NoteSearchBar(
            controller: _searchController,
            query: query,
            onChanged: _onQueryChanged,
            onClear: _clearSearch,
          ),
          if (hasQuery)
            SearchResultSummary(
              visibleCount: visibleNotes.length,
              totalCount: totalCount,
              query: query.trim(),
            ),
          Expanded(
            child: _buildContent(
              visibleAsync,
              hasNotes: hasNotes,
              query: query,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-note-button'),
        onPressed: _openAddDialog,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Tulis'),
      ),
    );
  }

  Widget _buildContent(
    AsyncValue<List<Note>> visibleAsync, {
    required bool hasNotes,
    required String query,
  }) {
    return visibleAsync.when(
      skipLoadingOnReload: true,
      loading: () => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Membaca catatan…'),
          ],
        ),
      ),
      error: (error, _) => _ErrorState(
        error: error,
        onRetry: () => ref.invalidate(notesProvider),
      ),
      data: (visible) {
        if (!hasNotes) return const _EmptyLibrary();
        if (visible.isEmpty) {
          return SearchEmptyState(query: query, onReset: _clearSearch);
        }
        final paged = visible.length > _visibleLimit
            ? visible.sublist(0, _visibleLimit)
            : visible;
        return _NotesList(
          controller: _scrollController,
          notes: paged,
          hasMore: visible.length > _visibleLimit,
          onRefresh: () async {
            setState(() => _visibleLimit = _pageSize);
            ref.invalidate(notesProvider);
            await ref.read(notesProvider.future);
          },
          onTap: (note) {
            if (note.id != null) context.push('/note/${note.id}');
          },
          onDelete: _confirmDelete,
        );
      },
    );
  }
}

class _NotesAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _NotesAppBar({required this.total});

  final int total;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: 68,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Catatan Saya',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
          ),
          Text(
            'v1.3.0+4 · Minggu 15',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.hintColor,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          key: const Key('open-security-button'),
          tooltip: 'Security Center',
          onPressed: () => context.push('/security'),
          icon: const Icon(Icons.verified_user_outlined, size: 20),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        IconButton(
          key: const Key('open-monitoring-button'),
          tooltip: 'Beta Monitoring',
          onPressed: () => context.push('/monitoring'),
          icon: const Icon(Icons.monitor_heart_outlined, size: 20),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        IconButton(
          key: const Key('open-gallery-button'),
          tooltip: 'Referensi Belajar',
          onPressed: () => context.push('/gallery'),
          icon: const Icon(Icons.photo_library_outlined, size: 20),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        IconButton(
          key: const Key('open-perf-button'),
          tooltip: 'Performance Lab',
          onPressed: () => context.push('/perf'),
          icon: const Icon(Icons.speed_rounded, size: 20),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 14,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 4),
                Text(
                  '$total',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.tonalIcon(
            key: const Key('open-ai-button'),
            onPressed: () => context.push('/ai'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.auto_awesome_rounded, size: 15),
            label: const Text('Tanya AI'),
          ),
        ),
      ],
    );
  }
}

class _NotesList extends StatelessWidget {
  const _NotesList({
    required this.controller,
    required this.notes,
    required this.hasMore,
    required this.onRefresh,
    required this.onTap,
    required this.onDelete,
  });

  final ScrollController controller;
  final List<Note> notes;
  final bool hasMore;
  final Future<void> Function() onRefresh;
  final void Function(Note note) onTap;
  final void Function(Note note) onDelete;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 4, bottom: 96),
        itemCount: notes.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == notes.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final note = notes[index];
          return NoteTile(
            key: ValueKey<int?>(note.id),
            note: note,
            onTap: () => onTap(note),
            onDelete: () => onDelete(note),
          );
        },
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.note_alt_outlined, size: 60, color: theme.hintColor),
            const SizedBox(height: 12),
            Text(
              'Belum ada catatan',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tekan tombol "Tulis" untuk membuat catatan pertama.\n'
              'Semua catatan tersimpan lokal di perangkat ini.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 46),
            const SizedBox(height: 12),
            Text(
              'Gagal membaca catatan lokal.',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('$error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
