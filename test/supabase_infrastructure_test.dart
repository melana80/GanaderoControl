import 'dart:typed_data';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ganadero_control/core/supabase/secure_session_storage.dart';
import 'package:ganadero_control/controllers/auth_controller.dart';
import 'package:ganadero_control/controllers/ui_event.dart';
import 'package:ganadero_control/data/repositories/auth_repository.dart';
import 'package:ganadero_control/data/repositories/finca_repository.dart';
import 'package:ganadero_control/data/storage/animal_photo_storage.dart';
import 'package:ganadero_control/domain/usecases.dart';
import 'package:ganadero_control/models/finca.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MemorySecureKeyValueStore implements SecureKeyValueStore {
  final values = <String, String>{};

  @override
  Future<bool> containsKey(String key) async => values.containsKey(key);

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _FakeAuthRepository implements AuthRepository {
  bool signupHasSession = false;
  AuthFailure? failure;
  bool signOutCalled = false;
  String? signupEmail;
  String? signupPassword;
  String? signupFullName;
  String? signupFarmName;

  @override
  bool get isAuthenticated => false;

  @override
  Stream<bool> get authenticationChanges => const Stream<bool>.empty();

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failure case final error?) throw error;
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String farmName,
  }) async {
    if (failure case final error?) throw error;
    signupEmail = email;
    signupPassword = password;
    signupFullName = fullName;
    signupFarmName = farmName;
    return signupHasSession;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    if (failure case final error?) throw error;
  }
}

class _FakeFincaRepository implements FincaRepository {
  @override
  Future<Finca> currentFinca() async => const Finca(
    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    nombre: 'Finca A',
    pais: 'Ecuador',
    moneda: 'USD',
  );

  @override
  Future<String> currentFincaId() async =>
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

  @override
  void clear() {}
}

void main() {
  group('Mensajes de errores de negocio', () {
    test('distingue validación, permisos, conexión y sesión expirada', () {
      expect(
        errorMessage(
          const ValidationException('Los litros deben ser mayores a 0'),
          'Error',
        ),
        'Error de validación: Los litros deben ser mayores a 0',
      );
      expect(
        errorMessage(
          PostgrestException(
            message: 'new row violates row-level security policy',
            code: '42501',
          ),
          'Error',
        ),
        startsWith('Error de permisos'),
      );
      expect(
        errorMessage(const SocketException('connection failed'), 'Error'),
        startsWith('Error de conexión'),
      );
      expect(
        errorMessage(
          PostgrestException(message: 'JWT expired', code: 'PGRST301'),
          'Error',
        ),
        startsWith('Sesión expirada'),
      );
    });

    test('explica cuando Auth limita temporalmente las solicitudes', () {
      expect(
        errorMessage(
          const AuthFailure('Too many requests'),
          'No se pudo crear la cuenta.',
        ),
        contains('límite temporal'),
      );
      expect(
        errorMessage(
          const AuthException('Rate limit exceeded', statusCode: '429'),
          'No se pudo crear la cuenta.',
        ),
        contains('límite temporal'),
      );
    });
  });

  group('AuthController', () {
    test('informa que se debe confirmar el correo si no hay sesión', () async {
      final controller = AuthController(_FakeAuthRepository());

      final hasSession = await controller.signUp(
        email: 'test@example.com',
        password: 'password',
        fullName: 'Test User',
        farmName: 'Test Farm',
      );

      expect(hasSession, isFalse);
      expect(controller.notice, contains('confirm'));
    });

    test('envía todos los campos de registro al repositorio', () async {
      final repository = _FakeAuthRepository()..signupHasSession = true;
      final controller = AuthController(repository);

      final hasSession = await controller.signUp(
        email: 'prueba@example.test',
        password: 'clave-segura',
        fullName: 'Persona de prueba',
        farmName: 'Finca de prueba',
      );

      expect(hasSession, isTrue);
      expect(repository.signupEmail, 'prueba@example.test');
      expect(repository.signupPassword, 'clave-segura');
      expect(repository.signupFullName, 'Persona de prueba');
      expect(repository.signupFarmName, 'Finca de prueba');
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('envía la solicitud de cierre de sesión al repositorio', () async {
      final repository = _FakeAuthRepository();
      final controller = AuthController(repository);

      await controller.signOut();

      expect(repository.signOutCalled, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('muestra errores de Auth y libera el estado de carga', () async {
      final repository = _FakeAuthRepository()
        ..failure = const AuthFailure('Credenciales incorrectas');
      final controller = AuthController(repository);

      final signedIn = await controller.signIn(
        email: 'test@example.com',
        password: 'wrong-password',
      );

      expect(signedIn, isFalse);
      expect(controller.errorMessage, 'Credenciales incorrectas');
      expect(controller.isLoading, isFalse);
    });
  });

  group('SecureSupabaseLocalStorage', () {
    test('persists and restores a session through secure storage', () async {
      final storage = SecureSupabaseLocalStorage(_MemorySecureKeyValueStore());

      expect(await storage.hasAccessToken(), isFalse);
      await storage.persistSession('sample-session');

      expect(await storage.hasAccessToken(), isTrue);
      expect(await storage.accessToken(), 'sample-session');
      await storage.removePersistedSession();
      expect(await storage.hasAccessToken(), isFalse);
      expect(await storage.accessToken(), isNull);
    });
  });

  group('AnimalPhotoStorage', () {
    final client = SupabaseClient('https://example.supabase.co', 'test-key');
    final storage = AnimalPhotoStorage(client, _FakeFincaRepository());

    test('rechaza animales sin formato UUID antes de subir', () {
      expect(
        storage.upload(
          animalId: 'also-not-a-uuid',
          bytes: Uint8List.fromList([1]),
          extension: 'png',
        ),
        throwsArgumentError,
      );
    });

    test('rechaza rutas de foto que no incluyen finca y animal', () {
      expect(
        storage.createSignedUrl(
          animalId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          objectPath: 'other/path.png',
        ),
        throwsArgumentError,
      );
    });

    test('rechaza URLs firmadas de otra finca antes de llamar a Storage', () {
      expect(
        storage.createSignedUrl(
          animalId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          objectPath:
              'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb/'
              'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb/1.png',
        ),
        throwsA(isA<AnimalPhotoException>()),
      );
    });

    test(
      'rechaza eliminar una foto de otra finca antes de llamar a Storage',
      () {
        expect(
          storage.delete(
            animalId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
            objectPath:
                'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb/'
                'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb/1.png',
          ),
          throwsA(isA<AnimalPhotoException>()),
        );
      },
    );
  });

  test('FincaRepository no consulta una finca sin sesión autenticada', () {
    final repository = SupabaseFincaRepository(
      SupabaseClient('https://example.supabase.co', 'test-key'),
    );

    expect(repository.currentFinca(), throwsA(isA<FincaSessionException>()));
    expect(repository.currentFincaId(), throwsA(isA<FincaSessionException>()));
  });
}
