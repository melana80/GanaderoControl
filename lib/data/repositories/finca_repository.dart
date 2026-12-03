import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/finca.dart';

class FincaSessionException implements Exception {
  const FincaSessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class FincaRepository {
  Future<Finca> currentFinca();
  Future<String> currentFincaId();
  void clear();
}

class SupabaseFincaRepository implements FincaRepository {
  SupabaseFincaRepository(this._client);

  final SupabaseClient _client;
  String? _userId;
  String? _fincaId;

  @override
  Future<Finca> currentFinca() async {
    if (_client.auth.currentUser == null) {
      throw const FincaSessionException(
        'No hay una sesión activa. Inicia sesión nuevamente.',
      );
    }

    final row = await _client
        .from('fincas')
        .select(
          'id, nombre, area_hectareas, direccion, municipio, departamento, '
          'pais, moneda, created_at, updated_at',
        )
        .maybeSingle();
    if (row == null) {
      throw const FincaSessionException(
        'No se encontró una finca asociada a esta cuenta.',
      );
    }
    return Finca.fromMap(row);
  }

  @override
  Future<String> currentFincaId() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const FincaSessionException(
        'No hay una sesión activa. Inicia sesión nuevamente.',
      );
    }
    if (_userId == user.id && _fincaId != null) {
      return _fincaId!;
    }

    final result = await _client.rpc('current_user_finca_id');
    final fincaId = result?.toString() ?? '';
    if (fincaId.isEmpty) {
      throw const FincaSessionException(
        'No se encontró una finca asociada a esta cuenta.',
      );
    }

    _userId = user.id;
    _fincaId = fincaId;
    return _fincaId!;
  }

  @override
  void clear() {
    _userId = null;
    _fincaId = null;
  }
}
