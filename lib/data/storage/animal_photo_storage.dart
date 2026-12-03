import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/finca_repository.dart';

class AnimalPhotoException implements Exception {
  const AnimalPhotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AnimalPhotoStorage {
  AnimalPhotoStorage(this._client, this._fincaRepository);

  static const bucket = 'animal-photos';
  static const _signedUrlSeconds = 3600;
  static const _maxBytes = 10 * 1024 * 1024;
  static final _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final _filenamePattern = RegExp(r'^\d+\.(jpg|jpeg|png|webp)$');

  final SupabaseClient _client;
  final FincaRepository _fincaRepository;
  final Map<String, _CachedUrl> _signedUrls = {};

  Future<String> upload({
    required String animalId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final fincaId = await _fincaRepository.currentFincaId();
    _validateUuid(fincaId, 'fincaId');
    _validateUuid(animalId, 'animalId');

    final normalizedExtension = extension.toLowerCase().replaceFirst('.', '');
    final contentType = switch (normalizedExtension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw ArgumentError.value(
        extension,
        'extension',
        'Formato no permitido',
      ),
    };
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'La imagen está vacía');
    }
    if (bytes.length > _maxBytes) {
      throw const AnimalPhotoException(
        'La foto supera el tamaño máximo permitido de 10 MB.',
      );
    }

    final timestamp = DateTime.now().toUtc().microsecondsSinceEpoch;
    final objectPath = '$fincaId/$animalId/$timestamp.$normalizedExtension';
    try {
      await _client.storage
          .from(bucket)
          .uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
    } on StorageException catch (error) {
      throw _storageFailure(error, 'subir la foto');
    } on SocketException {
      throw const AnimalPhotoException(
        'No se pudo conectar con Supabase para subir la foto.',
      );
    }
    return objectPath;
  }

  Future<String> createSignedUrl({
    required String animalId,
    required String objectPath,
  }) async {
    final fincaId = await _fincaRepository.currentFincaId();
    _validateOwnedObjectPath(objectPath, fincaId: fincaId, animalId: animalId);
    final cached = _signedUrls[objectPath];
    if (cached != null &&
        cached.expiresAt.isAfter(
          DateTime.now().add(const Duration(seconds: 30)),
        )) {
      return cached.url;
    }

    try {
      final url = await _client.storage
          .from(bucket)
          .createSignedUrl(objectPath, _signedUrlSeconds);
      _signedUrls[objectPath] = _CachedUrl(
        url,
        DateTime.now().add(const Duration(seconds: _signedUrlSeconds)),
      );
      return url;
    } on StorageException catch (error) {
      _signedUrls.remove(objectPath);
      throw _storageFailure(error, 'obtener la foto');
    } on SocketException {
      throw const AnimalPhotoException(
        'No se pudo conectar con Supabase para obtener la foto.',
      );
    }
  }

  Future<void> delete({
    required String animalId,
    required String objectPath,
  }) async {
    final fincaId = await _fincaRepository.currentFincaId();
    _validateOwnedObjectPath(objectPath, fincaId: fincaId, animalId: animalId);
    try {
      await _client.storage.from(bucket).remove([objectPath]);
    } on StorageException catch (error) {
      if (!_isNotFound(error)) {
        throw _storageFailure(error, 'eliminar la foto');
      }
    } on SocketException {
      throw const AnimalPhotoException(
        'No se pudo conectar con Supabase para eliminar la foto.',
      );
    }
    evict(objectPath);
  }

  void evict(String objectPath) {
    _signedUrls.remove(objectPath);
  }

  void clearCache() {
    _signedUrls.clear();
  }

  void _validateObjectPath(String objectPath) {
    final segments = objectPath.split('/');
    if (segments.length != 3 ||
        !_uuidPattern.hasMatch(segments[0]) ||
        !_uuidPattern.hasMatch(segments[1]) ||
        !_filenamePattern.hasMatch(segments[2])) {
      throw ArgumentError.value(
        objectPath,
        'objectPath',
        'Ruta de foto inválida',
      );
    }
  }

  void _validateOwnedObjectPath(
    String objectPath, {
    required String fincaId,
    required String animalId,
  }) {
    _validateUuid(animalId, 'animalId');
    _validateObjectPath(objectPath);
    final segments = objectPath.split('/');
    if (segments[0] != fincaId || segments[1] != animalId) {
      throw const AnimalPhotoException(
        'La fotografía no pertenece a la finca y al animal de esta sesión.',
      );
    }
  }

  void _validateUuid(String value, String name) {
    if (!_uuidPattern.hasMatch(value)) {
      throw ArgumentError.value(value, name, 'Se esperaba un UUID');
    }
  }

  AnimalPhotoException _storageFailure(StorageException error, String action) {
    switch (error.statusCode) {
      case '403':
        return AnimalPhotoException(
          'No tienes permisos para $action. Verifica tu sesión.',
        );
      case '404':
        return const AnimalPhotoException(
          'La foto no existe o ya fue eliminada.',
        );
      case '413':
        return const AnimalPhotoException(
          'La foto supera el tamaño máximo permitido de 10 MB.',
        );
    }
    final detail = error.message.trim();
    return AnimalPhotoException(
      detail.isEmpty ? 'No se pudo $action.' : 'No se pudo $action: $detail',
    );
  }

  bool _isNotFound(StorageException error) {
    if (error.statusCode == '404') return true;
    final message = error.message.toLowerCase();
    return error.statusCode == '400' &&
        (message.contains('not found') || message.contains('does not exist'));
  }
}

class _CachedUrl {
  const _CachedUrl(this.url, this.expiresAt);

  final String url;
  final DateTime expiresAt;
}
