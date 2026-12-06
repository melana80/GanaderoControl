import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repositories/animal_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/finca_repository.dart';
import '../data/repositories/repository_errors.dart';
import '../data/storage/animal_photo_storage.dart';
import '../domain/usecases.dart';

enum UiEventKind { toast, success }

class UiEvent {
  final String message;
  final UiEventKind kind;

  const UiEvent.toast(this.message) : kind = UiEventKind.toast;

  const UiEvent.success(this.message) : kind = UiEventKind.success;
}

String errorMessage(Object error, String fallback) {
  if (error is ValidationException) {
    return 'Error de validación: ${error.message}';
  }
  if (error is SocketException ||
      error is TimeoutException ||
      error is HttpException) {
    return 'Error de conexión. Comprueba tu conexión a internet e inténtalo '
        'nuevamente.';
  }
  if (error is FincaSessionException) {
    if (error.message.startsWith('No hay una sesión')) {
      return 'Sesión expirada. Inicia sesión nuevamente.';
    }
    return 'No hay una finca asociada a esta cuenta. Verifica la configuración '
        'de tu cuenta.';
  }
  if (error is AnimalPhotoException) return error.message;
  if (error is AnimalRepositoryException) return error.message;
  if (error is RecordUnavailableException) return error.toString();
  if (error is AuthFailure) {
    return _authError(error.message, fallback);
  }
  if (error is AuthException) {
    return _authError(error.message, fallback, statusCode: error.statusCode);
  }
  if (error is PostgrestException) {
    final message = error.message.toLowerCase();
    if (_isExpiredSession(error.code, message)) {
      return 'Sesión expirada. Inicia sesión nuevamente.';
    }
    if (error.code == '42501' ||
        error.code == '403' ||
        message.contains('permission denied') ||
        message.contains('row-level security')) {
      return 'Error de permisos. No tienes autorización para realizar esta '
          'operación.';
    }
    if (_isValidationCode(error.code)) {
      return 'Error de validación. Revisa los datos ingresados y vuelve a '
          'intentarlo.';
    }
    if (_isConnectionMessage(message)) {
      return 'Error de conexión. Comprueba tu conexión a internet e inténtalo '
          'nuevamente.';
    }
    return fallback;
  }
  if (error is StorageException) {
    final statusCode = error.statusCode;
    final message = error.message.toLowerCase();
    if (_isExpiredSession(statusCode, message)) {
      return 'Sesión expirada. Inicia sesión nuevamente.';
    }
    if (statusCode == '403') {
      return 'Error de permisos. No tienes autorización para acceder a este '
          'archivo.';
    }
    if (statusCode == '413') {
      return 'Error de validación. El archivo supera el tamaño permitido.';
    }
    if (statusCode == '404') {
      return 'El archivo solicitado no existe o ya fue eliminado.';
    }
    if (_isConnectionMessage(message)) {
      return 'Error de conexión. Comprueba tu conexión a internet e inténtalo '
          'nuevamente.';
    }
    return fallback;
  }
  if (error is FormatException) {
    return 'No se pudieron interpretar los datos recibidos. Intenta recargar '
        'la pantalla; si el problema continúa, contacta soporte.';
  }
  return fallback;
}

String _authError(String message, String fallback, {String? statusCode}) {
  final normalized = message.toLowerCase();
  if (statusCode == '429' ||
      normalized.contains('too many requests') ||
      normalized.contains('rate limit') ||
      normalized.contains('over_email_send_rate_limit')) {
    return 'Se alcanzó el límite temporal de intentos. Espera un momento y '
        'vuelve a intentarlo.';
  }
  if (_isExpiredSession(statusCode, normalized)) {
    return 'Sesión expirada. Inicia sesión nuevamente.';
  }
  if (statusCode == '403') {
    return 'Error de permisos. La cuenta no tiene autorización para esta '
        'operación.';
  }
  if (normalized.contains('invalid login credentials') ||
      normalized.contains('invalid_credentials')) {
    return 'Correo o contraseña incorrectos.';
  }
  if (normalized.contains('credenciales incorrectas')) {
    return message;
  }
  if (normalized.contains('email not confirmed')) {
    return 'Confirma tu correo electrónico antes de iniciar sesión.';
  }
  if (normalized.contains('already registered') ||
      normalized.contains('user already exists')) {
    return 'Ya existe una cuenta con ese correo electrónico.';
  }
  if (_isConnectionMessage(normalized)) {
    return 'Error de conexión. Comprueba tu conexión a internet e inténtalo '
        'nuevamente.';
  }
  return fallback;
}

bool _isExpiredSession(String? code, String message) {
  return code == '401' ||
      code == 'PGRST301' ||
      message.contains('jwt expired') ||
      message.contains('token expired') ||
      message.contains('expired token') ||
      message.contains('session expired') ||
      message.contains('refresh token');
}

bool _isValidationCode(String? code) {
  return code == '23502' ||
      code == '23503' ||
      code == '23505' ||
      code == '23514' ||
      code == '22P02';
}

bool _isConnectionMessage(String message) {
  return message.contains('socket') ||
      message.contains('connection') ||
      message.contains('network') ||
      message.contains('timed out') ||
      message.contains('timeout') ||
      message.contains('failed host lookup') ||
      message.contains('clientexception');
}
