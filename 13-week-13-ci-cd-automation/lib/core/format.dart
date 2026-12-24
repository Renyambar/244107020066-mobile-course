/// Pembantu format waktu (murni Dart, tanpa package `intl`).
String formatDateTime(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
      '${two(dt.hour)}.${two(dt.minute)}';
}

/// "baru saja" / "5 menit lalu" / tanggal lengkap untuk catatan lama.
String formatRelative(DateTime dt, {DateTime? now}) {
  final clock = now ?? DateTime.now();
  final diff = clock.difference(dt);
  if (diff.inSeconds < 60) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return formatDateTime(dt);
}
