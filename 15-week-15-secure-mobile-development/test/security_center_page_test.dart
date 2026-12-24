import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/features/security/presentation/pages/security_center_page.dart';

import 'security_hardening_test.dart';

void main() {
  testWidgets(
    'SecurityCenterPage simulasi login, rotasi 401, logout, dan uji negatif',
    (tester) async {
      final fakeStore = FakeTokenStore();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [tokenStoreProvider.overrideWithValue(fakeStore)],
          child: const MaterialApp(home: SecurityCenterPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Security Center'), findsOneWidget);
      expect(find.textContaining('Tidak Terautentikasi'), findsOneWidget);

      await tester.tap(find.byKey(const Key('security-login-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sesi Aktif'), findsOneWidget);
      expect(find.textContaining('eyJ_...9042'), findsOneWidget);

      await tester.tap(find.byKey(const Key('security-refresh-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('eyJ_...3319'), findsOneWidget);

      await tester.tap(find.byKey(const Key('security-logout-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tidak Terautentikasi'), findsOneWidget);

      await tester.tap(find.byKey(const Key('security-negative-check-button')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Validasi Origin: Ditolak: Cleartext HTTP ditolak'),
        findsOneWidget,
      );
      expect(find.textContaining('[REDACTED_EMAIL]'), findsOneWidget);
    },
  );
}
