import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Versi kandidat rilis hardened Minggu 15 (harus selaras dengan `pubspec.yaml`).
const String kBetaReleaseVersion = '1.3.0+4';

/// Exception non-fatal buatan untuk memverifikasi alur pelaporan Crashlytics.
class BetaTelemetryCheckException implements Exception {
  const BetaTelemetryCheckException(this.message);

  final String message;

  @override
  String toString() => 'BetaTelemetryCheckException: $message';
}

/// Jenis aktivitas telemetry yang dicatat pada sesi pengujian beta.
enum TelemetryLogKind { analytics, nonFatal, fatalGuard }

/// Catatan terstruktur (sudah disanitasi) untuk ditampilkan pada UI monitoring.
@immutable
class TelemetryLogEntry {
  const TelemetryLogEntry({
    required this.timestamp,
    required this.kind,
    required this.name,
    required this.parameters,
    required this.dispatchedToFirebase,
    required this.statusNote,
  });

  final DateTime timestamp;
  final TelemetryLogKind kind;
  final String name;
  final Map<String, Object> parameters;
  final bool dispatchedToFirebase;
  final String statusNote;
}

const Set<String> _blockedParameterKeys = {
  'email',
  'password',
  'pass',
  'token',
  'access_token',
  'refresh_token',
  'fcm_token',
  'api_key',
  'apikey',
  'authorization',
  'cookie',
  'secret',
  'nim',
  'nik',
  'phone',
  'user_id',
  'userid',
  'body',
  'content',
  'message',
  'note_body',
  'prompt',
};

final RegExp _emailPattern = RegExp(
  r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
);
final RegExp _bearerPattern = RegExp(
  r'(Bearer\s+[A-Za-z0-9._-]+|AIza[0-9A-Za-z_-]{10,}|sk-[A-Za-z0-9]{10,})',
  caseSensitive: false,
);
final RegExp _querySecretPattern = RegExp(
  r'([?&](?:token|key|api_key|secret|auth)=)[^&\s]+',
  caseSensitive: false,
);

/// Menyaring parameter telemetry agar tidak mengandung PII, token, atau isi
/// catatan pengguna sebelum dikirim ke Analytics maupun Crashlytics.
Map<String, Object> sanitizeTelemetryParameters(Map<String, Object?> raw) {
  final result = <String, Object>{};
  for (final entry in raw.entries) {
    final normalizedKey = entry.key.trim().toLowerCase();
    if (normalizedKey.isEmpty ||
        _blockedParameterKeys.contains(normalizedKey)) {
      continue;
    }
    final value = entry.value;
    if (value == null) continue;

    if (value is num || value is bool) {
      result[normalizedKey] = value;
      continue;
    }

    var text = value.toString().trim();
    if (text.isEmpty) continue;
    text = text.replaceAll(_emailPattern, '[REDACTED_EMAIL]');
    text = text.replaceAll(_bearerPattern, '[REDACTED_SECRET]');
    text = text.replaceAllMapped(
      _querySecretPattern,
      (m) => '${m.group(1)}[REDACTED]',
    );
    if (text.length > 80) {
      text = text.substring(0, 80);
    }
    result[normalizedKey] = text;
  }
  return result;
}

/// Kontrak layanan telemetry aplikasi untuk pengujian rilis beta.
abstract class TelemetryService {
  bool get isFirebaseReady;
  bool get isCrashlyticsSupported;
  List<TelemetryLogEntry> get recentLogs;

  Future<TelemetryLogEntry> logBetaFeedbackSent({
    required String screenName,
    String rating = 'helpful',
    Map<String, Object?> extraParameters = const {},
  });

  Future<TelemetryLogEntry> recordTestNonFatalError({
    required String screenName,
  });

  Future<TelemetryLogEntry> triggerTestFatalCrash({bool simulateOnly = false});
}

/// Implementasi `TelemetryService` menggunakan Firebase Analytics & Crashlytics
/// dengan fallback aman ke log lokal saat `google-services.json` belum terpasang.
class FirebaseTelemetryService implements TelemetryService {
  FirebaseTelemetryService({
    this.firebaseReadyOverride,
    this.crashlyticsSupportedOverride,
  });

  final bool? firebaseReadyOverride;
  final bool? crashlyticsSupportedOverride;
  final List<TelemetryLogEntry> _logs = <TelemetryLogEntry>[];

  @override
  bool get isFirebaseReady => firebaseReadyOverride ?? Firebase.apps.isNotEmpty;

  @override
  bool get isCrashlyticsSupported =>
      crashlyticsSupportedOverride ?? (!kIsWeb && isFirebaseReady);

  @override
  List<TelemetryLogEntry> get recentLogs => List.unmodifiable(_logs);

  @override
  Future<TelemetryLogEntry> logBetaFeedbackSent({
    required String screenName,
    String rating = 'helpful',
    Map<String, Object?> extraParameters = const {},
  }) async {
    final params = sanitizeTelemetryParameters({
      ...extraParameters,
      'screen_name': screenName,
      'rating': rating,
      'release_version': kBetaReleaseVersion,
    });

    var dispatched = false;
    var statusNote =
        'Tersimpan di log lokal (Firebase belum terkonfigurasi pada build ini).';

    if (isFirebaseReady) {
      await FirebaseAnalytics.instance.logEvent(
        name: 'beta_feedback_sent',
        parameters: params,
      );
      dispatched = true;
      statusNote = 'Terkirim ke Firebase Analytics (event beta_feedback_sent).';
    }

    final entry = TelemetryLogEntry(
      timestamp: DateTime.now(),
      kind: TelemetryLogKind.analytics,
      name: 'beta_feedback_sent',
      parameters: params,
      dispatchedToFirebase: dispatched,
      statusNote: statusNote,
    );
    _logs.insert(0, entry);
    return entry;
  }

  @override
  Future<TelemetryLogEntry> recordTestNonFatalError({
    required String screenName,
  }) async {
    final safeParams = sanitizeTelemetryParameters({
      'screen_name': screenName,
      'release_version': kBetaReleaseVersion,
      'check_type': 'non_fatal_verification',
    });
    final exception = BetaTelemetryCheckException(
      'Verifikasi non-fatal Crashlytics dari $screenName ($kBetaReleaseVersion)',
    );

    var dispatched = false;
    var statusNote =
        'Error non-fatal tercatat di log lokal (Crashlytics menunggu konfigurasi Firebase Android).';

    if (isCrashlyticsSupported) {
      await FirebaseCrashlytics.instance.setCustomKey(
        'release_version',
        kBetaReleaseVersion,
      );
      await FirebaseCrashlytics.instance.recordError(
        exception,
        StackTrace.current,
        reason: 'Beta telemetry non-fatal verification',
        fatal: false,
      );
      dispatched = true;
      statusNote = 'Terkirim ke Firebase Crashlytics sebagai non-fatal error.';
    }

    final entry = TelemetryLogEntry(
      timestamp: DateTime.now(),
      kind: TelemetryLogKind.nonFatal,
      name: 'BetaTelemetryCheckException',
      parameters: safeParams,
      dispatchedToFirebase: dispatched,
      statusNote: statusNote,
    );
    _logs.insert(0, entry);
    return entry;
  }

  @override
  Future<TelemetryLogEntry> triggerTestFatalCrash({
    bool simulateOnly = false,
  }) async {
    final safeParams = sanitizeTelemetryParameters({
      'release_version': kBetaReleaseVersion,
      'crash_test_mode': simulateOnly ? 'simulated' : 'native',
    });

    if (!simulateOnly && isCrashlyticsSupported) {
      FirebaseCrashlytics.instance.crash();
    }

    final entry = TelemetryLogEntry(
      timestamp: DateTime.now(),
      kind: TelemetryLogKind.fatalGuard,
      name: 'fatal_crash_verification',
      parameters: safeParams,
      dispatchedToFirebase: !simulateOnly && isCrashlyticsSupported,
      statusNote: isCrashlyticsSupported && !simulateOnly
          ? 'Crash fatal uji dipicu pada perangkat uji.'
          : 'Simulasi konfirmasi crash fatal dicatat aman (tidak mematikan sesi web/test).',
    );
    _logs.insert(0, entry);
    return entry;
  }
}
