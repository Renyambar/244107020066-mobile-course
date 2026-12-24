import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/telemetry/telemetry_service.dart';
import '../providers/monitoring_providers.dart';

/// Halaman verifikasi rilis beta (Minggu 14): status kandidat rilis,
/// uji event Analytics non-sensitif (`beta_feedback_sent`), uji error
/// non-fatal Crashlytics, serta dialog konfirmasi uji crash fatal.
class BetaMonitoringPage extends ConsumerStatefulWidget {
  const BetaMonitoringPage({super.key});

  @override
  ConsumerState<BetaMonitoringPage> createState() => _BetaMonitoringPageState();
}

class _BetaMonitoringPageState extends ConsumerState<BetaMonitoringPage> {
  String? _statusMessage;

  Future<void> _sendAnalyticsEvent() async {
    final entry = await ref
        .read(telemetryLogProvider.notifier)
        .sendFeedbackEvent();
    if (!mounted) return;
    setState(() {
      _statusMessage = entry.statusNote;
    });
  }

  Future<void> _sendNonFatal() async {
    final entry = await ref
        .read(telemetryLogProvider.notifier)
        .sendNonFatalError();
    if (!mounted) return;
    setState(() {
      _statusMessage = entry.statusNote;
    });
  }

  Future<void> _confirmFatalCrash() async {
    final service = ref.read(telemetryServiceProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Uji Crash Fatal?'),
        content: const Text(
          'Pengujian crash fatal hanya dijalankan pada build dan perangkat uji. '
          'Jika Firebase Crashlytics belum terkonfigurasi, aksi ini dicatat '
          'sebagai simulasi aman tanpa PII.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm-fatal-crash-button'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Konfirmasi Uji Crash'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final entry = await ref
        .read(telemetryLogProvider.notifier)
        .triggerFatalCrash(simulateOnly: !service.isCrashlyticsSupported);
    if (!mounted) return;
    setState(() {
      _statusMessage = entry.statusNote;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = ref.watch(telemetryServiceProvider);
    final logs = ref.watch(telemetryLogProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Beta Monitoring',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _ReleaseStatusCard(
            isFirebaseReady: service.isFirebaseReady,
            isCrashlyticsSupported: service.isCrashlyticsSupported,
          ),
          const SizedBox(height: 12),
          if (_statusMessage != null) ...[
            Container(
              key: const Key('telemetry-status-banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.7,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _statusMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Verifikasi Telemetry (Non-PII)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('send-analytics-button'),
            onPressed: _sendAnalyticsEvent,
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Kirim Event Analytics (beta_feedback_sent)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('send-non-fatal-button'),
            onPressed: _sendNonFatal,
            icon: const Icon(Icons.bug_report_outlined),
            label: const Text('Uji Error Non-Fatal'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('open-fatal-dialog-button'),
            onPressed: _confirmFatalCrash,
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(
                color: theme.colorScheme.error.withValues(alpha: 0.5),
              ),
            ),
            icon: const Icon(Icons.warning_amber_rounded),
            label: const Text('Uji Crash Fatal (Perangkat Uji)'),
          ),
          const SizedBox(height: 20),
          Text(
            'Log Telemetry Sesi Ini (${logs.length})',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD6E5E0)),
              ),
              child: Text(
                'Belum ada event telemetry tercatat. Jalankan salah satu tombol '
                'verifikasi di atas untuk melihat payload yang sudah disanitasi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.hintColor,
                ),
              ),
            )
          else
            ...logs.map((entry) => _TelemetryLogCard(entry: entry)),
        ],
      ),
    );
  }
}

class _ReleaseStatusCard extends StatelessWidget {
  const _ReleaseStatusCard({
    required this.isFirebaseReady,
    required this.isCrashlyticsSupported,
  });

  final bool isFirebaseReady;
  final bool isCrashlyticsSupported;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6E5E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Kandidat Rilis Beta v$kBetaReleaseVersion',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _StatusRow(
            label: 'Firebase Core',
            value: isFirebaseReady ? 'Terhubung' : 'Mode Demonstrasi Lokal',
          ),
          const SizedBox(height: 4),
          _StatusRow(
            label: 'Crashlytics',
            value: isCrashlyticsSupported
                ? 'Aktif (Android)'
                : 'Menunggu google-services.json',
          ),
          const SizedBox(height: 4),
          const _StatusRow(
            label: 'Filter PII',
            value: 'Aktif (email, token, & isi catatan disaring)',
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _TelemetryLogCard extends StatelessWidget {
  const _TelemetryLogCard({required this.entry});

  final TelemetryLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeText = switch (entry.kind) {
      TelemetryLogKind.analytics => 'ANALYTICS',
      TelemetryLogKind.nonFatal => 'NON-FATAL',
      TelemetryLogKind.fatalGuard => 'FATAL-GUARD',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E5E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.name,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Params: ${entry.parameters}',
            style: theme.textTheme.labelSmall?.copyWith(color: theme.hintColor),
          ),
          const SizedBox(height: 4),
          Text(entry.statusNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
