import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/telemetry/telemetry_service.dart';

/// Provider tunggal layanan telemetry beta untuk seluruh aplikasi.
final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return FirebaseTelemetryService();
});

/// State log aktivitas telemetry terbaru untuk ditampilkan di Beta Monitoring.
class TelemetryLogNotifier extends Notifier<List<TelemetryLogEntry>> {
  @override
  List<TelemetryLogEntry> build() {
    return ref.watch(telemetryServiceProvider).recentLogs;
  }

  Future<TelemetryLogEntry> sendFeedbackEvent() async {
    final entry = await ref
        .read(telemetryServiceProvider)
        .logBetaFeedbackSent(screenName: 'monitoring');
    state = List.unmodifiable(ref.read(telemetryServiceProvider).recentLogs);
    return entry;
  }

  Future<TelemetryLogEntry> sendNonFatalError() async {
    final entry = await ref
        .read(telemetryServiceProvider)
        .recordTestNonFatalError(screenName: 'monitoring');
    state = List.unmodifiable(ref.read(telemetryServiceProvider).recentLogs);
    return entry;
  }

  Future<TelemetryLogEntry> triggerFatalCrash({
    bool simulateOnly = true,
  }) async {
    final entry = await ref
        .read(telemetryServiceProvider)
        .triggerTestFatalCrash(simulateOnly: simulateOnly);
    state = List.unmodifiable(ref.read(telemetryServiceProvider).recentLogs);
    return entry;
  }
}

final telemetryLogProvider =
    NotifierProvider<TelemetryLogNotifier, List<TelemetryLogEntry>>(
      TelemetryLogNotifier.new,
    );
