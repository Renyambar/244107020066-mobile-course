import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/pinned_dio_client.dart';
import '../../../../core/security/app_logger.dart';
import '../../../../core/security/token_store.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

final sessionLifecycleProvider = Provider<SessionLifecycleManager>(
  (ref) => SessionLifecycleManager(ref.watch(tokenStoreProvider)),
);

/// Halaman Security Center (Minggu 15): menampilkan status hardening aplikasi,
/// simulasi siklus hidup token pada [TokenStore], serta verifikasi redaksi log
/// dan penolakan cleartext HTTP.
class SecurityCenterPage extends ConsumerStatefulWidget {
  const SecurityCenterPage({super.key});

  @override
  ConsumerState<SecurityCenterPage> createState() => _SecurityCenterPageState();
}

class _SecurityCenterPageState extends ConsumerState<SecurityCenterPage> {
  AuthSessionState _session = const AuthSessionState.unauthenticated();
  String? _negativeCheckResult;
  String? _redactedLogPreview;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final loaded = await ref.read(sessionLifecycleProvider).loadCurrent();
    if (!mounted) return;
    setState(() => _session = loaded);
  }

  Future<void> _simulateLogin() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(sessionLifecycleProvider)
          .login(
            accessToken: 'eyJ_demo_access_token_v15_9042',
            refreshToken: 'rt_demo_refresh_token_v15_7718',
          );
      if (!mounted) return;
      setState(() => _session = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _simulateRefresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(sessionLifecycleProvider)
          .refreshSession(
            onRefresh: (refreshToken) async => (
              access: 'eyJ_rotated_access_token_v15_3319',
              refresh: 'rt_rotated_refresh_token_v15_8821',
            ),
          );
      if (!mounted) return;
      setState(() => _session = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _simulateLogout() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final next = await ref.read(sessionLifecycleProvider).logout();
      if (!mounted) return;
      setState(() => _session = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _runNegativeChecks() {
    String originMessage;
    try {
      validateHttpsOrigin('http://api.kampus-tidak-aman.example/notes');
      originMessage = 'GAGAL: HTTP cleartext tidak ditolak';
    } on ArgumentError catch (err) {
      originMessage = 'Ditolak: ${err.message}';
    }

    final redacted = AppLogger.redact(
      'User user.uji@polinema.ac.id Bearer secret_token_123456 ?api_key=AIzaSyDummyKey12345',
    );

    setState(() {
      _negativeCheckResult = originMessage;
      _redactedLogPreview = redacted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Security Center',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _HardeningSummaryCard(theme: theme),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFD6E5E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Siklus Hidup Token (Secure Storage)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Status: ${_session.isAuthenticated ? "Sesi Aktif" : "Tidak Terautentikasi"} · Generasi #${_session.generation}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Token tersamar: ${_session.maskedAccessToken ?? "-"}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _session.lastAction,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('security-login-button'),
                        onPressed: _busy ? null : _simulateLogin,
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Login Sesi Uji'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('security-refresh-button'),
                        onPressed: _busy ? null : _simulateRefresh,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Rotasi 401'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('security-logout-button'),
                        onPressed: _busy ? null : _simulateLogout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Logout'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFD6E5E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Uji Negatif Origin & Redaksi Log',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Memverifikasi bahwa URL HTTP cleartext ditolak dan PII/kredensial disamarkan sebelum dicatat.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    key: const Key('security-negative-check-button'),
                    onPressed: _runNegativeChecks,
                    icon: const Icon(Icons.shield_outlined, size: 18),
                    label: const Text('Jalankan Uji Negatif'),
                  ),
                  if (_negativeCheckResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5FAF8),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD6E5E0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Validasi Origin: $_negativeCheckResult',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Redaksi Log: $_redactedLogPreview',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HardeningSummaryCard extends StatelessWidget {
  const _HardeningSummaryCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final checks = [
      ('M1 / M9', 'Secure Storage + EncryptedSharedPreferences aktif'),
      ('M5', 'Cleartext HTTP ditolak + TLS Pinning Dio siap pakai'),
      ('M6', 'Redaksi PII/secret pada log & guard kDebugMode'),
      (
        'M7 / M8',
        'R8/Obfuscation, allowBackup=false, FLAG_SECURE (${kReleaseMode ? "Release" : "Debug/Web"})',
      ),
    ];

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFD6E5E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Hardening Minggu 15 (v1.3.0+4)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final (code, desc) in checks)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        code,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(desc, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
