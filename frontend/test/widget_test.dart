import 'package:flutter_test/flutter_test.dart';
import 'package:tuurn1/core/validators.dart';
import 'package:tuurn1/services/auth_service.dart';

void main() {
  group('Validators', () {
    test('nama minimal 3 karakter', () {
      expect(Validators.name('ab'), 'Nama minimal 3 karakter');
      expect(Validators.name('  a '), 'Nama minimal 3 karakter');
      expect(Validators.name('Eni'), isNull);
    });

    test('format email', () {
      expect(Validators.email('abc'), 'Format email tidak valid');
      expect(Validators.email('abc@'), 'Format email tidak valid');
      expect(Validators.email('abc@gmail'), 'Format email tidak valid');
      expect(Validators.email('nama@gmail.com'), isNull);
    });

    test('no hp lengkap', () {
      expect(Validators.phone('0812'), 'No HP tidak lengkap');
      expect(Validators.phone(''), 'No HP tidak lengkap');
      expect(Validators.phone('081234567890'), isNull);
      expect(Validators.phone('+6281234567890'), isNull);
    });

    test('password minimal 8 karakter', () {
      expect(Validators.password('1234567'), 'Password minimal 8 karakter');
      expect(Validators.password('12345678'), isNull);
    });

    test('konfirmasi password', () {
      expect(
        Validators.confirmPassword('12345678', '1234567'),
        'Password tidak sama',
      );
      expect(Validators.confirmPassword('12345678', ''), 'Password tidak sama');
      expect(Validators.confirmPassword('12345678', '12345678'), isNull);
    });
  });

  group('AppUser', () {
    test('dibuat dari data API dan nama depan terbaca', () {
      final user = AppUser.fromJson({
        'name': 'Enjel Putri',
        'email': 'nama@gmail.com',
        'phone': '081234567890',
        'avatar_id': 'otter',
      });

      expect(user.firstName, 'Enjel');
      expect(user.email, 'nama@gmail.com');
      expect(user.avatarId, 'otter');
    });

    test('avatar bawaan dipakai kalau server tidak mengirim avatar_id', () {
      final user = AppUser.fromJson({
        'name': 'Enjel Putri',
        'email': 'nama@gmail.com',
        'phone': '081234567890',
      });

      expect(user.avatarId, kDefaultAvatarId);
    });
  });
}
