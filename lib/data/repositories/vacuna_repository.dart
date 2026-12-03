import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/vacuna.dart';
import '../data_change_notifier.dart';
import 'finca_repository.dart';
import 'repository_errors.dart';

abstract class VacunaRepository {
  Future<List<Vacuna>> getAll();
  Future<Vacuna?> getById(String id);
  Future<String> add(Vacuna vacuna);
  Future<void> update(Vacuna vacuna);
  Future<void> delete(String id);
}

class VacunaRepositoryImpl implements VacunaRepository {
  VacunaRepositoryImpl(this._client, this._fincaRepository, this._changes);

  static const _table = 'vacunas';

  final SupabaseClient _client;
  final FincaRepository _fincaRepository;
  final DataChangeNotifier _changes;

  @override
  Future<List<Vacuna>> getAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('fecha_aplicacion', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Vacuna.fromMap).toList();
  }

  @override
  Future<Vacuna?> getById(String id) async {
    final row = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return Vacuna.fromMap(row);
  }

  @override
  Future<String> add(Vacuna vacuna) async {
    final fincaId = await _fincaRepository.currentFincaId();
    final inserted = await _client
        .from(_table)
        .insert({..._fields(vacuna), 'finca_id': fincaId})
        .select('id')
        .single();
    _changes.notifyChanged();
    return inserted['id'] as String;
  }

  @override
  Future<void> update(Vacuna vacuna) async {
    final updated = await _client
        .from(_table)
        .update(_fields(vacuna))
        .eq('id', vacuna.id)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw const RecordUnavailableException('vacuna');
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
      throw const RecordUnavailableException('vacuna');
    }
    _changes.notifyChanged();
  }

  Map<String, Object?> _fields(Vacuna vacuna) {
    return {
      'animal_id': vacuna.animalId,
      'tipo': vacuna.tipo.trim(),
      'fecha_aplicacion': vacuna.fechaAplicacion,
      'proxima_fecha': vacuna.proximaFecha.trim().isEmpty
          ? null
          : vacuna.proximaFecha,
    };
  }
}
