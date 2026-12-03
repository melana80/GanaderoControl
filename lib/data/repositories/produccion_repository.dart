import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/produccion.dart';
import '../data_change_notifier.dart';
import 'finca_repository.dart';
import 'repository_errors.dart';

abstract class ProduccionRepository {
  Future<List<Produccion>> getAll();
  Future<Produccion?> getById(String id);
  Future<List<Produccion>> getByAnimal(String animalId);
  Future<String> add(Produccion produccion);
  Future<void> update(Produccion produccion);
  Future<void> delete(String id);
}

class ProduccionRepositoryImpl implements ProduccionRepository {
  ProduccionRepositoryImpl(this._client, this._fincaRepository, this._changes);

  static const _table = 'producciones';

  final SupabaseClient _client;
  final FincaRepository _fincaRepository;
  final DataChangeNotifier _changes;

  @override
  Future<List<Produccion>> getAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('fecha', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Produccion.fromMap).toList();
  }

  @override
  Future<Produccion?> getById(String id) async {
    final row = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return Produccion.fromMap(row);
  }

  @override
  Future<List<Produccion>> getByAnimal(String animalId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('animal_id', animalId)
        .order('fecha', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Produccion.fromMap).toList();
  }

  @override
  Future<String> add(Produccion produccion) async {
    final fincaId = await _fincaRepository.currentFincaId();
    final inserted = await _client
        .from(_table)
        .insert({..._fields(produccion), 'finca_id': fincaId})
        .select('id')
        .single();
    _changes.notifyChanged();
    return inserted['id'] as String;
  }

  @override
  Future<void> update(Produccion produccion) async {
    final updated = await _client
        .from(_table)
        .update(_fields(produccion))
        .eq('id', produccion.id)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw const RecordUnavailableException('producción');
    }
    _changes.notifyChanged();
  }

  @override
  Future<void> delete(String id) async {
    final deleted = await _client
        .from(_table)
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (deleted == null) {
      throw const RecordUnavailableException('producción');
    }
    _changes.notifyChanged();
  }

  Map<String, Object?> _fields(Produccion produccion) {
    return {
      'animal_id': produccion.animalId,
      'fecha': produccion.fecha,
      'turno': produccion.turno,
      'litros': produccion.litros,
    };
  }
}
