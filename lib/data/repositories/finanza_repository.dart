import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/finanza.dart';
import '../data_change_notifier.dart';
import 'finca_repository.dart';
import 'repository_errors.dart';

abstract class FinanzaRepository {
  Future<List<Finanza>> getAll();
  Future<Finanza?> getById(String id);
  Future<String> add(Finanza finanza);
  Future<void> update(Finanza finanza);
  Future<void> delete(String id);
}

class FinanzaRepositoryImpl implements FinanzaRepository {
  FinanzaRepositoryImpl(this._client, this._fincaRepository, this._changes);

  static const _table = 'finanzas';

  final SupabaseClient _client;
  final FincaRepository _fincaRepository;
  final DataChangeNotifier _changes;

  @override
  Future<List<Finanza>> getAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('fecha', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Finanza.fromMap).toList();
  }

  @override
  Future<Finanza?> getById(String id) async {
    final row = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return Finanza.fromMap(row);
  }

  @override
  Future<String> add(Finanza finanza) async {
    final fincaId = await _fincaRepository.currentFincaId();
    final inserted = await _client
        .from(_table)
        .insert({..._fields(finanza), 'finca_id': fincaId})
        .select('id')
        .single();
    _changes.notifyChanged();
    return inserted['id'] as String;
  }

  @override
  Future<void> update(Finanza finanza) async {
    final updated = await _client
        .from(_table)
        .update(_fields(finanza))
        .eq('id', finanza.id)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw const RecordUnavailableException('financiero');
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
      throw const RecordUnavailableException('financiero');
    }
    _changes.notifyChanged();
  }

  Map<String, Object?> _fields(Finanza finanza) {
    return {
      'fecha': finanza.fecha,
      'tipo': finanza.tipo,
      'categoria': finanza.categoria.trim(),
      'monto': finanza.monto,
      'descripcion': finanza.descripcion.trim(),
    };
  }
}
