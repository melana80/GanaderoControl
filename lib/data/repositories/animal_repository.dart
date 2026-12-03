import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/animal.dart';
import '../data_change_notifier.dart';
import '../storage/animal_photo_storage.dart';
import 'finca_repository.dart';

class AnimalRepositoryException implements Exception {
  const AnimalRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

abstract class AnimalRepository {
  Future<List<Animal>> getAll();
  Future<Animal?> getById(String id);
  Future<String> add(Animal animal);
  Future<void> update(Animal animal);
  Future<void> delete(String id);
}

class AnimalRepositoryImpl implements AnimalRepository {
  AnimalRepositoryImpl(
    this._client,
    this._fincaRepository,
    this._photos,
    this._changes,
  );

  static const _table = 'animales';

  final SupabaseClient _client;
  final FincaRepository _fincaRepository;
  final AnimalPhotoStorage _photos;
  final DataChangeNotifier _changes;

  @override
  Future<List<Animal>> getAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('codigo', ascending: true);
    return Future.wait(rows.map(_toAnimal));
  }

  @override
  Future<Animal?> getById(String id) async {
    final row = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return _toAnimal(row);
  }

  @override
  Future<String> add(Animal animal) async {
    final fincaId = await _fincaRepository.currentFincaId();
    final inserted = await _client
        .from(_table)
        .insert({..._fields(animal), 'finca_id': fincaId})
        .select('id')
        .single();
    final id = inserted['id'] as String;

    final localPath = _localPhotoPath(animal.fotoUri);
    if (localPath != null) {
      String? objectPath;
      try {
        objectPath = await _uploadPhoto(localPath, id);
        await _client
            .from(_table)
            .update({'foto_path': objectPath})
            .eq('id', id);
      } on Object catch (error, stackTrace) {
        final cleanupErrors = <Object>[];
        if (objectPath != null) {
          try {
            await _photos.delete(animalId: id, objectPath: objectPath);
          } on Object catch (cleanupError) {
            cleanupErrors.add(cleanupError);
          }
        }
        if (cleanupErrors.isEmpty) {
          try {
            await _client.from(_table).delete().eq('id', id);
          } on Object catch (cleanupError) {
            cleanupErrors.add(cleanupError);
          }
        }
        _changes.notifyChanged();
        if (cleanupErrors.isNotEmpty) {
          throw AnimalRepositoryException(
            'No se pudo completar el registro y hubo errores al limpiar los '
            'datos temporales: ${cleanupErrors.join('; ')}',
            cause: error,
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    }

    _changes.notifyChanged();
    return id;
  }

  @override
  Future<void> update(Animal animal) async {
    final localPath = _localPhotoPath(animal.fotoUri);
    final previousPath = animal.fotoPath;
    String? uploadedPath;

    if (localPath != null) {
      uploadedPath = await _uploadPhoto(localPath, animal.id);
    }

    try {
      final updated = await _client
          .from(_table)
          .update({..._fields(animal), 'foto_path': ?uploadedPath})
          .eq('id', animal.id)
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw const AnimalRepositoryException(
          'No se encontró el animal o no tienes permiso para modificarlo.',
        );
      }
    } on Object catch (error, stackTrace) {
      if (uploadedPath != null) {
        try {
          await _photos.delete(animalId: animal.id, objectPath: uploadedPath);
        } on Object catch (cleanupError) {
          throw AnimalRepositoryException(
            'No se pudo guardar el animal y tampoco eliminar la nueva foto: '
            '$cleanupError',
            cause: error,
          );
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    _changes.notifyChanged();
    if (uploadedPath != null &&
        previousPath != null &&
        previousPath != uploadedPath) {
      try {
        await _photos.delete(animalId: animal.id, objectPath: previousPath);
      } on Object catch (error) {
        throw AnimalRepositoryException(
          'El animal se actualizó, pero no se pudo eliminar la foto anterior: '
          '$error',
          cause: error,
        );
      }
    }
  }

  @override
  Future<void> delete(String id) async {
    final row = await _client
        .from(_table)
        .select('foto_path')
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw const AnimalRepositoryException(
        'No se encontró el animal o no tienes permiso para eliminarlo.',
      );
    }
    final objectPath = row['foto_path'] as String?;

    if (objectPath != null && objectPath.isNotEmpty) {
      await _photos.delete(animalId: id, objectPath: objectPath);
    }

    try {
      final deleted = await _client
          .from(_table)
          .delete()
          .eq('id', id)
          .select('id')
          .maybeSingle();
      if (deleted == null) {
        throw const AnimalRepositoryException(
          'No se encontró el animal o no tienes permiso para eliminarlo.',
        );
      }
    } on Object catch (error) {
      if (objectPath != null && objectPath.isNotEmpty) {
        try {
          await _client.from(_table).update({'foto_path': null}).eq('id', id);
        } on Object catch (cleanupError) {
          throw AnimalRepositoryException(
            'La foto se eliminó, pero el animal no pudo eliminarse ni '
            'actualizarse su referencia: $cleanupError',
            cause: error,
          );
        }
      }
      _changes.notifyChanged();
      throw AnimalRepositoryException(
        objectPath == null || objectPath.isEmpty
            ? 'No se pudo eliminar el animal: $error'
            : 'La foto se eliminó, pero no se pudo eliminar el animal.',
        cause: error,
      );
    }
    _changes.notifyChanged();
  }

  Future<Animal> _toAnimal(Map<String, dynamic> row) async {
    final fotoPath = row['foto_path'] as String?;
    String? fotoUri;
    String? fotoError;
    if (fotoPath != null && fotoPath.isNotEmpty) {
      try {
        fotoUri = await _photos.createSignedUrl(
          animalId: row['id'].toString(),
          objectPath: fotoPath,
        );
      } on AnimalPhotoException catch (error) {
        fotoError = error.message;
      }
    }
    return Animal.fromMap(row, fotoUri: fotoUri, fotoError: fotoError);
  }

  Map<String, Object?> _fields(Animal animal) {
    return {
      'codigo': animal.codigo.trim(),
      'nombre': animal.nombre.trim(),
      'tipo': animal.tipo,
      'raza': animal.raza.trim(),
      'sexo': animal.sexo,
      'fecha_nacimiento': animal.fechaNacimiento,
      'peso_actual_kg': animal.pesoActual,
      'madre_nombre': animal.madreNombre.trim(),
      'madre_raza': animal.madreRaza.trim(),
      'padre_nombre': animal.padreNombre.trim(),
      'padre_raza': animal.padreRaza.trim(),
      'activo': animal.activo,
      'estado_reproductivo': animal.estadoReproductivo,
      'partos': animal.partos,
      'motivo_estado': animal.motivoEstado.trim(),
    };
  }

  Future<String> _uploadPhoto(String localPath, String animalId) async {
    final file = File(localPath);
    if (!await file.exists()) {
      throw const AnimalPhotoException(
        'La foto temporal seleccionada ya no está disponible.',
      );
    }
    final extension = p
        .extension(localPath)
        .toLowerCase()
        .replaceFirst('.', '');
    final bytes = await file.readAsBytes();
    final objectPath = await _photos.upload(
      animalId: animalId,
      bytes: bytes,
      extension: extension,
    );
    return objectPath;
  }

  String? _localPhotoPath(String? fotoUri) {
    final value = fotoUri?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return null;
    }
    return value;
  }
}
