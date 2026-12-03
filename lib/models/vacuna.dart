class Vacuna {
  final String id;
  final String fincaId;
  final String animalId;
  final String tipo;
  final String fechaAplicacion;
  final String proximaFecha;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Vacuna({
    this.id = '',
    this.fincaId = '',
    this.animalId = '',
    this.tipo = '',
    this.fechaAplicacion = '',
    this.proximaFecha = '',
    this.createdAt,
    this.updatedAt,
  });

  factory Vacuna.fromMap(Map<String, dynamic> map) {
    return Vacuna(
      id: _requiredText(map, 'id'),
      fincaId: _requiredText(map, 'finca_id'),
      animalId: _requiredText(map, 'animal_id'),
      tipo: _requiredText(map, 'tipo'),
      fechaAplicacion: _requiredDateText(map, 'fecha_aplicacion'),
      proximaFecha: _dateText(map['proxima_fecha']),
      createdAt: _dateTimeValue(map['created_at']),
      updatedAt: _dateTimeValue(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'finca_id': fincaId,
      'animal_id': animalId,
      'tipo': tipo,
      'fecha_aplicacion': fechaAplicacion,
      'proxima_fecha': proximaFecha.trim().isEmpty ? null : proximaFecha,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Vacuna.fromSqliteMap(Map<String, Object?> map) {
    return Vacuna(
      id: _idText(map['id']),
      animalId: _idText(map['animalId']),
      tipo: (map['tipo'] as String?) ?? '',
      fechaAplicacion: (map['fechaAplicacion'] as String?) ?? '',
      proximaFecha: (map['proximaFecha'] as String?) ?? '',
    );
  }

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'animalId': animalId,
      'tipo': tipo,
      'fechaAplicacion': fechaAplicacion,
      'proximaFecha': proximaFecha,
    };
  }
}

String _idText(Object? value) => value?.toString() ?? '';

String _requiredText(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is String) return value;
  throw FormatException('El campo remoto "$key" no es texto.');
}

String _requiredDateText(Map<String, dynamic> map, String key) {
  final value = map[key];
  final text = _dateText(value);
  if (text.isNotEmpty && DateTime.tryParse(text) != null) return text;
  throw FormatException('El campo remoto "$key" no contiene una fecha válida.');
}

String _dateText(Object? value) {
  if (value is DateTime) {
    final y = value.year.toString().padLeft(4, '0');
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
  return value?.toString() ?? '';
}

DateTime? _dateTimeValue(Object? value) {
  if (value is DateTime) return value;
  final text = value?.toString();
  if (text == null || text.isEmpty) return null;
  return DateTime.tryParse(text);
}
