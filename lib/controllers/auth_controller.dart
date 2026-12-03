import 'package:flutter/foundation.dart';

import '../data/repositories/auth_repository.dart';
import 'ui_event.dart' as events;

class AuthController extends ChangeNotifier {
  AuthController(this._repository);

  final AuthRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  String? _notice;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get notice => _notice;

  Future<bool> signIn({required String email, required String password}) async {
    final completed = await _run(
      () async {
        await _repository.signIn(email: email, password: password);
        return true;
      },
      fallback:
          'No se pudo iniciar sesión. Verifica tus datos e inténtalo '
          'nuevamente.',
    );
    return completed ?? false;
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String farmName,
  }) async {
    final hasSession = await _run(
      () => _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
        farmName: farmName,
      ),
      fallback:
          'No se pudo crear la cuenta. Verifica tus datos e inténtalo '
          'nuevamente.',
    );
    if (hasSession == false && _errorMessage == null) {
      _notice = 'Revisa tu correo para confirmar la cuenta e iniciar sesión.';
      notifyListeners();
    }
    return hasSession ?? false;
  }

  Future<void> signOut() async {
    await _run(() async {
      await _repository.signOut();
      return true;
    }, fallback: 'No se pudo cerrar la sesión. Inténtalo nuevamente.');
  }

  void clearMessages() {
    _errorMessage = null;
    _notice = null;
    notifyListeners();
  }

  Future<T?> _run<T>(
    Future<T> Function() operation, {
    required String fallback,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _notice = null;
    notifyListeners();
    try {
      return await operation();
    } on Object catch (error) {
      _errorMessage = events.errorMessage(error, fallback);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
