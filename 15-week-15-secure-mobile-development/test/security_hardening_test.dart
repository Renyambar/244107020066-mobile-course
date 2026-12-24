import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/core/network/dio_client.dart';
import 'package:week15_secure_mobile_development/core/network/pinned_dio_client.dart';
import 'package:week15_secure_mobile_development/core/security/app_logger.dart';
import 'package:week15_secure_mobile_development/core/security/token_store.dart';

class FakeTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> save(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

void main() {
  group('TokenStore & SessionLifecycleManager', () {
    test('login menyimpan token dan logout menghapus token', () async {
      final store = FakeTokenStore();
      final manager = SessionLifecycleManager(store);

      final loggedIn = await manager.login(
        accessToken: 'access_token_123456',
        refreshToken: 'refresh_token_123456',
      );
      expect(loggedIn.isAuthenticated, isTrue);
      expect(await store.readAccess(), 'access_token_123456');
      expect(await store.readRefresh(), 'refresh_token_123456');
      expect(loggedIn.maskedAccessToken, 'acce...3456');

      final loggedOut = await manager.logout();
      expect(loggedOut.isAuthenticated, isFalse);
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test(
      'refresh yang selesai setelah logout tidak menghidupkan sesi',
      () async {
        final store = FakeTokenStore();
        final manager = SessionLifecycleManager(store);
        await manager.login(
          accessToken: 'access_1_abcdef',
          refreshToken: 'refresh_1_abcdef',
        );

        final state = await manager.refreshSession(
          onRefresh: (refreshToken) async {
            await manager.logout();
            return (access: 'access_2_new', refresh: 'refresh_2_new');
          },
        );

        expect(state.isAuthenticated, isFalse);
        expect(await store.readAccess(), isNull);
      },
    );

    test('refresh gagal (401/403) menghapus token lokal', () async {
      final store = FakeTokenStore();
      final manager = SessionLifecycleManager(store);
      await manager.login(
        accessToken: 'access_1_abcdef',
        refreshToken: 'refresh_1_abcdef',
      );

      final state = await manager.refreshSession(onRefresh: (_) async => null);
      expect(state.isAuthenticated, isFalse);
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });
  });

  group('API Security & Certificate Pinning', () {
    test('validateHttpsOrigin menolak cleartext HTTP dan menerima HTTPS', () {
      expect(
        () => validateHttpsOrigin('http://api.example.com/v1'),
        throwsArgumentError,
      );
      expect(
        () => createOptimizedDio(baseUrl: 'http://api.example.com'),
        throwsArgumentError,
      );

      final valid = validateHttpsOrigin(
        'https://generativelanguage.googleapis.com',
      );
      expect(valid.scheme, 'https');
    });

    test('buildPinnedDio menolak koneksi tanpa CA terpercaya & nonaktifkan redirect', () async {
      final dio = buildPinnedDio(
        pinnedCaBytes: const <int>[],
        baseUrl: 'https://127.0.0.1:1',
      );
      expect(dio.options.followRedirects, isFalse);
      await expectLater(dio.get<String>('/ping'), throwsA(isA<DioException>()));
    });
  });

  group('AppLogger Redaction', () {
    test('menyamarkan email, Bearer token, API key, dan query secret', () {
      const raw =
          'Login reny@polinema.ac.id header Bearer tok_99999999 key AIzaSyFakeKey12345678 ?token=abc123';
      final redacted = AppLogger.redact(raw);

      expect(redacted, isNot(contains('reny@polinema.ac.id')));
      expect(redacted, isNot(contains('tok_99999999')));
      expect(redacted, isNot(contains('AIzaSyFakeKey12345678')));
      expect(redacted, isNot(contains('abc123')));
      expect(redacted, contains('[REDACTED_EMAIL]'));
      expect(redacted, contains('[REDACTED_SECRET]'));
      expect(redacted, contains('?token=[REDACTED]'));
    });
  });

  group('Android Manifest & Network Config Hardening', () {
    test('AndroidManifest menonaktifkan backup dan cleartext traffic', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(
        manifest,
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );

      final netConfig = File(
        'android/app/src/main/res/xml/network_security_config.xml',
      ).readAsStringSync();
      expect(netConfig, contains('cleartextTrafficPermitted="false"'));
    });
  });
}
