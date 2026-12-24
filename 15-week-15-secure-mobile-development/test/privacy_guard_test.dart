import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/privacy_guard.dart';

void main() {
  group('PrivacyGuard.validate', () {
    test('menerima pertanyaan biasa', () {
      expect(PrivacyGuard.validate('Bagaimana tips belajar fokus?'), isNull);
      expect(
        PrivacyGuard.validate('Jelaskan cara membuat ringkasan catatan.'),
        isNull,
      );
      expect(
        PrivacyGuard.validate('Apa itu Clean Architecture di Flutter?'),
        isNull,
      );
    });

    test('menolak teks kosong atau hanya spasi', () {
      expect(PrivacyGuard.validate(''), contains('Tulis pertanyaan'));
      expect(PrivacyGuard.validate('   \n  '), contains('Tulis pertanyaan'));
    });

    test('menolak pertanyaan lebih dari 500 karakter', () {
      final longText = 'a' * 501;
      expect(PrivacyGuard.validate(longText), contains('maksimal 500'));
      expect(PrivacyGuard.validate('a' * 500), isNull);
    });

    test('menolak NIK 16 digit', () {
      expect(
        PrivacyGuard.validate('NIK saya 3507012345678901, tolong dicek.'),
        PrivacyGuard.privacyMessage,
      );
    });

    test('menolak nomor HP format Indonesia', () {
      expect(
        PrivacyGuard.validate('Hubungi 081234567890 ya'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('Nomor saya +6281234567890'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('WA 6281234567890'),
        PrivacyGuard.privacyMessage,
      );
    });

    test('menolak alamat email', () {
      expect(
        PrivacyGuard.validate('Kirim ke reny@example.com'),
        PrivacyGuard.privacyMessage,
      );
    });

    test('menolak alamat jalan dan kode pos', () {
      expect(
        PrivacyGuard.validate('Saya tinggal di Jl. Merdeka No. 10'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('Alamat rumah kode pos 65145'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('RT 05 RW 02 Kelurahan Sukoharjo'),
        PrivacyGuard.privacyMessage,
      );
    });

    test('menolak kata sandi, rekening, dan OTP', () {
      expect(
        PrivacyGuard.validate('Kata sandi akun saya adalah rahasia123'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('Nomor rekening saya 1234567890'),
        PrivacyGuard.privacyMessage,
      );
      expect(
        PrivacyGuard.validate('Kode OTP saya 998877'),
        PrivacyGuard.privacyMessage,
      );
    });

    test('isSafe mengikuti hasil validate', () {
      expect(PrivacyGuard.isSafe('Tips belajar fokus'), isTrue);
      expect(PrivacyGuard.isSafe('NIK 3507012345678901'), isFalse);
    });
  });
}
