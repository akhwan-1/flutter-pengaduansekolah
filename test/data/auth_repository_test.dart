import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:learning_flutter/core/supabase_client.dart';
import 'package:learning_flutter/data/repositories/repositories.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

void main() {
  late MockSupabaseClient client;
  late MockGoTrueClient auth;
  late MockFunctionsClient functions;
  late AuthRepository repo;

  setUp(() {
    client = MockSupabaseClient();
    auth = MockGoTrueClient();
    functions = MockFunctionsClient();
    when(() => client.auth).thenReturn(auth);
    when(() => client.functions).thenReturn(functions);
    setSupabaseClientForTest(client);
    repo = AuthRepository();
  });

  tearDown(() => setSupabaseClientForTest(null));

  group('signInSiswa', () {
    test('NIS kosong langsung throw tanpa memanggil Supabase', () async {
      await expectLater(repo.signInSiswa('  ', 'x'), throwsException);
      verifyNever(() => auth.signInWithPassword(
          email: any(named: 'email'), password: any(named: 'password')));
    });

    test('memakai email alias NIS@siswa.app', () async {
      when(() => auth.signInWithPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => AuthResponse());

      await repo.signInSiswa(' 12345 ', 'rahasia');

      verify(() => auth.signInWithPassword(
            email: '12345@siswa.app',
            password: 'rahasia',
          )).called(1);
    });

    test('error Supabase diteruskan ke pemanggil', () async {
      when(() => auth.signInWithPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenThrow(const AuthException('Invalid login credentials'));

      await expectLater(
        repo.signInSiswa('12345', 'salah'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('signInAdmin', () {
    test('memakai email alias username@admin.app', () async {
      when(() => auth.signInWithPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => AuthResponse());

      await repo.signInAdmin('kepsek', 'admin123');

      verify(() => auth.signInWithPassword(
            email: 'kepsek@admin.app',
            password: 'admin123',
          )).called(1);
    });

    test('username kosong langsung throw', () async {
      await expectLater(repo.signInAdmin('', 'x'), throwsException);
      verifyNever(() => auth.signInWithPassword(
          email: any(named: 'email'), password: any(named: 'password')));
    });
  });

  group('registerSiswa', () {
    test('password kurang dari 6 karakter ditolak sebelum panggil API', () async {
      await expectLater(
        repo.registerSiswa(nis: '1', nama: 'A', kelas: 'X', password: '12345'),
        throwsException,
      );
      verifyNever(() => functions.invoke(any(), body: any(named: 'body')));
    });

    test('field kosong ditolak sebelum panggil API', () async {
      await expectLater(
        repo.registerSiswa(nis: '', nama: 'A', kelas: 'X', password: '123456'),
        throwsException,
      );
      verifyNever(() => functions.invoke(any(), body: any(named: 'body')));
    });

    test('status non-200 melempar pesan error dari server', () async {
      when(() => functions.invoke('register-student', body: any(named: 'body')))
          .thenAnswer(
        (_) async => FunctionResponse(
          status: 400,
          data: {'error': 'NIS sudah terdaftar'},
        ),
      );

      await expectLater(
        repo.registerSiswa(nis: '9', nama: 'B', kelas: 'XI', password: '123456'),
        throwsA(predicate((e) => e.toString().contains('NIS sudah terdaftar'))),
      );
    });

    test('sukses 200 tidak melempar', () async {
      when(() => functions.invoke('register-student', body: any(named: 'body')))
          .thenAnswer((_) async => FunctionResponse(status: 200));

      await expectLater(
        repo.registerSiswa(nis: '9', nama: 'B', kelas: 'XI', password: '123456'),
        completes,
      );
    });
  });
}
