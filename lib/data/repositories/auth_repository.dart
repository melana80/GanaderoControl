import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}

abstract class AuthRepository {
  bool get isAuthenticated;
  Stream<bool> get authenticationChanges;

  Future<void> signIn({required String email, required String password});

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String farmName,
  });

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isAuthenticated => _client.auth.currentSession != null;

  @override
  Stream<bool> get authenticationChanges =>
      _client.auth.onAuthStateChange.map((event) => event.session != null);

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } on SocketException {
      throw const AuthFailure('No se pudo conectar con Supabase.');
    }
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String farmName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nombre_completo': fullName.trim(),
          'finca_nombre': farmName.trim(),
        },
      );
      return response.session != null;
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } on SocketException {
      throw const AuthFailure('No se pudo conectar con Supabase.');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } on SocketException {
      throw const AuthFailure('No se pudo conectar con Supabase.');
    }
  }
}
