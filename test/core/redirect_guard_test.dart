import 'package:flutter_test/flutter_test.dart';
import 'package:learning_flutter/core/constants.dart';
import 'package:learning_flutter/core/router/redirect_guard.dart';

void main() {
  Map<String, dynamic> siswa({String status = 'active'}) => {
        'role': AppConstants.roleSiswa,
        'account_status': status,
      };
  const admin = {'role': AppConstants.roleAdmin};

  group('redirectPath — public routes', () {
    test('guest di / tetap di /', () {
      expect(redirectPath(loc: '/', loggedIn: false, profile: null), isNull);
    });

    test('guest di /login dan /register tetap', () {
      expect(redirectPath(loc: '/login', loggedIn: false, profile: null), isNull);
      expect(redirectPath(loc: '/register', loggedIn: false, profile: null), isNull);
    });

    test('siswa aktif login dari / diarahkan ke /app', () {
      expect(redirectPath(loc: '/', loggedIn: true, profile: siswa()), '/app');
    });

    test('admin login dari / diarahkan ke /admin', () {
      expect(redirectPath(loc: '/', loggedIn: true, profile: admin), '/admin');
    });

    test('siswa pending tidak diarahkan ke /app', () {
      expect(
        redirectPath(loc: '/', loggedIn: true, profile: siswa(status: 'pending')),
        isNull,
      );
    });
  });

  group('redirectPath — student area', () {
    test('guest ke /app diarahkan ke /login', () {
      expect(redirectPath(loc: '/app', loggedIn: false, profile: null), '/login');
    });

    test('login tapi profile null ke /login', () {
      expect(redirectPath(loc: '/app', loggedIn: true, profile: null), '/login');
    });

    test('admin yang masuk /app diarahkan ke /admin', () {
      expect(redirectPath(loc: '/app/complaints', loggedIn: true, profile: admin), '/admin');
    });

    test('siswa aktif boleh di /app', () {
      expect(redirectPath(loc: '/app', loggedIn: true, profile: siswa()), isNull);
    });

    test('siswa pending di /app diarahkan ke /login', () {
      expect(
        redirectPath(loc: '/app', loggedIn: true, profile: siswa(status: 'pending')),
        '/login',
      );
    });
  });

  group('redirectPath — admin area', () {
    test('guest ke /admin diarahkan ke /login', () {
      expect(redirectPath(loc: '/admin', loggedIn: false, profile: null), '/login');
    });

    test('siswa yang masuk /admin diarahkan ke /app', () {
      expect(redirectPath(loc: '/admin', loggedIn: true, profile: siswa()), '/app');
    });

    test('admin boleh di /admin', () {
      expect(redirectPath(loc: '/admin/complaints', loggedIn: true, profile: admin), isNull);
    });
  });
}
