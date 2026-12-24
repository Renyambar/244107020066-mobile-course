import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/core/telemetry/telemetry_service.dart';
import 'package:week15_secure_mobile_development/features/monitoring/presentation/pages/beta_monitoring_page.dart';
import 'package:week15_secure_mobile_development/features/monitoring/presentation/providers/monitoring_providers.dart';

void main() {
  group('sanitizeTelemetryParameters', () {
    test('menghapus key PII dan rahasia serta menjaga parameter aman', () {
      final sanitized = sanitizeTelemetryParameters({
        'screen_name': 'home',
        'rating': 'helpful',
        'email': 'reny@example.com',
        'token': 'Bearer secret-token-123456',
        'api_key': 'AIzaSyDummyKey12345',
        'nim': '244107020066',
        'user_id': 'user-99',
        'note_body': 'Isi catatan pribadi',
        'retry_count': 2,
        'is_beta': true,
      });

      expect(sanitized.containsKey('email'), isFalse);
      expect(sanitized.containsKey('token'), isFalse);
      expect(sanitized.containsKey('api_key'), isFalse);
      expect(sanitized.containsKey('nim'), isFalse);
      expect(sanitized.containsKey('user_id'), isFalse);
      expect(sanitized.containsKey('note_body'), isFalse);
      expect(sanitized['screen_name'], 'home');
      expect(sanitized['rating'], 'helpful');
      expect(sanitized['retry_count'], 2);
      expect(sanitized['is_beta'], isTrue);
    });

    test(
      'menyamarkan pola email, bearer token, dan query rahasia di nilai string',
      () {
        final sanitized = sanitizeTelemetryParameters({
          'summary':
              'Kontak user@polinema.ac.id dengan Bearer abcdef1234567890',
          'route': '/detail?token=rahasia123&tab=info',
        });

        expect(sanitized['summary'], contains('[REDACTED_EMAIL]'));
        expect(sanitized['summary'], contains('[REDACTED_SECRET]'));
        expect(sanitized['route'], '/detail?token=[REDACTED]&tab=info');
      },
    );
  });

  group('FirebaseTelemetryService (mode lokal)', () {
    test('mencatat event beta_feedback_sent tanpa PII', () async {
      final service = FirebaseTelemetryService(
        firebaseReadyOverride: false,
        crashlyticsSupportedOverride: false,
      );

      final entry = await service.logBetaFeedbackSent(
        screenName: 'home',
        extraParameters: {'email': 'bocorkah@example.com'},
      );

      expect(entry.kind, TelemetryLogKind.analytics);
      expect(entry.name, 'beta_feedback_sent');
      expect(entry.dispatchedToFirebase, isFalse);
      expect(entry.parameters['screen_name'], 'home');
      expect(entry.parameters['release_version'], kBetaReleaseVersion);
      expect(entry.parameters.containsKey('email'), isFalse);
      expect(service.recentLogs, hasLength(1));
    });

    test('mencatat error non-fatal BetaTelemetryCheckException', () async {
      final service = FirebaseTelemetryService(
        firebaseReadyOverride: false,
        crashlyticsSupportedOverride: false,
      );

      final entry = await service.recordTestNonFatalError(
        screenName: 'monitoring',
      );

      expect(entry.kind, TelemetryLogKind.nonFatal);
      expect(entry.name, 'BetaTelemetryCheckException');
      expect(entry.parameters['check_type'], 'non_fatal_verification');
    });

    test(
      'simulasi crash fatal aman dicatat tanpa melempar exception',
      () async {
        final service = FirebaseTelemetryService(
          firebaseReadyOverride: false,
          crashlyticsSupportedOverride: false,
        );

        final entry = await service.triggerTestFatalCrash(simulateOnly: true);

        expect(entry.kind, TelemetryLogKind.fatalGuard);
        expect(entry.name, 'fatal_crash_verification');
        expect(entry.parameters['crash_test_mode'], 'simulated');
      },
    );
  });

  group('BetaMonitoringPage widget', () {
    Widget buildSubject() {
      final service = FirebaseTelemetryService(
        firebaseReadyOverride: false,
        crashlyticsSupportedOverride: false,
      );
      return ProviderScope(
        overrides: [telemetryServiceProvider.overrideWithValue(service)],
        child: const MaterialApp(home: BetaMonitoringPage()),
      );
    }

    testWidgets('mengirim event analytics, non-fatal, dan dialog crash fatal', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.text('Kandidat Rilis Beta v$kBetaReleaseVersion'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('send-analytics-button')));
      await tester.pumpAndSettle();
      expect(find.text('beta_feedback_sent'), findsOneWidget);

      await tester.tap(find.byKey(const Key('send-non-fatal-button')));
      await tester.pumpAndSettle();
      expect(find.text('BetaTelemetryCheckException'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-fatal-dialog-button')));
      await tester.pumpAndSettle();
      expect(find.text('Uji Crash Fatal?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-fatal-crash-button')));
      await tester.pumpAndSettle();
      expect(find.text('fatal_crash_verification'), findsOneWidget);
    });
  });
}
