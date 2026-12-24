import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _initialized = false;

/// Inisialisasi factory SQLite untuk desktop (Windows/Linux/macOS).
/// Pada Android/iOS, sqflite menggunakan implementasi native bawaan.
void initNotesDbFactory() {
  if (_initialized) return;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  _initialized = true;
}
