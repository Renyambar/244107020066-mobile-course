import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'notes_db_platform_io.dart'
    if (dart.library.js_interop) 'notes_db_platform_web.dart';

/// Nama database lokal aplikasi Minggu 12 (melanjutkan catatan Minggu 9–11).
const notesDbName = 'week10_notes.db';

Future<void> _onCreate(Database db, int version) async {
  await db.execute('''
    CREATE TABLE notes(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      body TEXT NOT NULL DEFAULT '',
      updated_at TEXT NOT NULL
    )
  ''');
}

/// Satu-satunya tempat membuka koneksi SQLite.
///
/// Di web memakai SQLite-wasm (`sqflite_common_ffi_web`), di desktop memakai
/// `sqflite_common_ffi`, dan di Android/iOS tetap `sqflite` native.
Future<Database> openNotesDb() async {
  initNotesDbFactory();
  if (kIsWeb) {
    return openDatabase(notesDbName, version: 1, onCreate: _onCreate);
  }
  final dir = await getDatabasesPath();
  return openDatabase(
    p.join(dir, notesDbName),
    version: 1,
    onCreate: _onCreate,
  );
}
