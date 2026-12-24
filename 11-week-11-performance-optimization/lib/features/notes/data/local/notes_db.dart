import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Nama database lokal aplikasi Minggu 10 (melanjutkan catatan Minggu 9).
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
/// Di web (demo layout mobile lewat browser) kita memakai SQLite-wasm dari
/// `sqflite_common_ffi_web`; di Android/iOS tetap `sqflite` native.
Future<Database> openNotesDb() async {
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
    return openDatabase(notesDbName, version: 1, onCreate: _onCreate);
  }
  final dir = await getDatabasesPath();
  return openDatabase(
    p.join(dir, notesDbName),
    version: 1,
    onCreate: _onCreate,
  );
}
