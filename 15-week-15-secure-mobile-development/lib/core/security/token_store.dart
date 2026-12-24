import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Kontrak penyimpanan token autentikasi agar mudah diuji dengan implementasi palsu.
abstract interface class TokenStore {
  Future<void> save(String access, String refresh);

  Future<String?> readAccess();

  Future<String?> readRefresh();

  Future<void> clear();
}

/// Implementasi [TokenStore] menggunakan `flutter_secure_storage` (Keystore/Keychain)
/// dengan `EncryptedSharedPreferences` aktif pada Android.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  static const String _sessionKey = 'secure_session_tokens';

  @override
  Future<void> save(String access, String refresh) async {
    final payload = jsonEncode(<String, String>{
      'access': access,
      'refresh': refresh,
    });
    await _storage.write(key: _sessionKey, value: payload);
  }

  Future<Map<String, dynamic>?> _readPayload() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      await clear();
    }
    return null;
  }

  @override
  Future<String?> readAccess() async {
    final payload = await _readPayload();
    final value = payload?['access'];
    return value is String && value.isNotEmpty ? value : null;
  }

  @override
  Future<String?> readRefresh() async {
    final payload = await _readPayload();
    final value = payload?['refresh'];
    return value is String && value.isNotEmpty ? value : null;
  }

  @override
  Future<void> clear() => _storage.delete(key: _sessionKey);
}

/// Status sesi lokal untuk demonstrasi siklus hidup token (login, refresh, logout).
@immutable
class AuthSessionState {
  const AuthSessionState({
    required this.isAuthenticated,
    required this.generation,
    required this.maskedAccessToken,
    required this.lastAction,
  });

  const AuthSessionState.unauthenticated({
    int generation = 0,
    String lastAction = 'Belum ada sesi aktif',
  }) : this(
         isAuthenticated: false,
         generation: generation,
         maskedAccessToken: null,
         lastAction: lastAction,
       );

  final bool isAuthenticated;
  final int generation;
  final String? maskedAccessToken;
  final String lastAction;
}

/// Pengelola siklus hidup token dengan proteksi `generation` agar refresh yang
/// tertunda tidak menghidupkan kembali sesi setelah pengguna melakukan logout.
class SessionLifecycleManager {
  SessionLifecycleManager(this._store);

  final TokenStore _store;
  int _generation = 0;

  int get generation => _generation;

  static String maskToken(String token) {
    if (token.length <= 8) return '***';
    return '${token.substring(0, 4)}...${token.substring(token.length - 4)}';
  }

  Future<AuthSessionState> loadCurrent() async {
    final access = await _store.readAccess();
    if (access == null) {
      return AuthSessionState.unauthenticated(generation: _generation);
    }
    return AuthSessionState(
      isAuthenticated: true,
      generation: _generation,
      maskedAccessToken: maskToken(access),
      lastAction: 'Sesi dipulihkan dari secure storage',
    );
  }

  Future<AuthSessionState> login({
    required String accessToken,
    required String refreshToken,
  }) async {
    _generation += 1;
    await _store.save(accessToken, refreshToken);
    return AuthSessionState(
      isAuthenticated: true,
      generation: _generation,
      maskedAccessToken: maskToken(accessToken),
      lastAction: 'Login berhasil · token disimpan di secure storage',
    );
  }

  /// Menyimulasikan rotasi token saat backend mengembalikan `401`.
  /// Jika sesi sudah di-logout sebelum refresh selesai, hasil refresh dibuang.
  Future<AuthSessionState> refreshSession({
    required Future<({String access, String refresh})?> Function(
      String refreshToken,
    )
    onRefresh,
  }) async {
    final startGeneration = _generation;
    final currentRefresh = await _store.readRefresh();
    if (currentRefresh == null) {
      return AuthSessionState.unauthenticated(
        generation: _generation,
        lastAction: 'Refresh ditolak: tidak ada refresh token aktif',
      );
    }

    final nextTokens = await onRefresh(currentRefresh);
    if (_generation != startGeneration) {
      return AuthSessionState.unauthenticated(
        generation: _generation,
        lastAction: 'Refresh dibatalkan karena sesi sudah dicabut',
      );
    }
    if (nextTokens == null) {
      await logout(reason: 'Refresh gagal (401/403) · token lokal dihapus');
      return AuthSessionState.unauthenticated(
        generation: _generation,
        lastAction: 'Refresh gagal (401/403) · token lokal dihapus',
      );
    }

    await _store.save(nextTokens.access, nextTokens.refresh);
    return AuthSessionState(
      isAuthenticated: true,
      generation: _generation,
      maskedAccessToken: maskToken(nextTokens.access),
      lastAction: 'Token dirotasi setelah 401',
    );
  }

  Future<AuthSessionState> logout({
    String reason = 'Logout · token dicabut dan dihapus dari secure storage',
  }) async {
    _generation += 1;
    await _store.clear();
    return AuthSessionState.unauthenticated(
      generation: _generation,
      lastAction: reason,
    );
  }
}
