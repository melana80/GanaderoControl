class Produccion {
  final String id;
  final String fincaId;
  final String animalId;
  final String fecha;
  final String turno;
  final double litros;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Produccion({
    this.id = '',
    this.fincaId = '',
    this.animalId = '',
    this.fecha = '',
    this.turno = 'Mañana',
    this.litros = 0.0,
    this.createdAt,
    this.updatedAt,
  });

  factory Produccion.fromMap(Map<String, dynamic> map) {
    return Produccion(
      id: _requiredText(map, 'id'),
      fincaId: _requiredText(map, 'finca_id'),
      animalId: _requiredText(map, 'animal_id'),
      fecha: _requiredDateText(map, 'fecha'),
      turno: _requiredText(map, 'turno'),
      litros: _requiredDouble(map, 'litros'),
      createdAt: _dateTimeValue(map['created_at']),
      updatedAt: _dateTimeValue(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'finca_id': fincaId,
      'animal_id': animalId,
      'fecha': fecha,
      'turno': turno,
      'litros': litros,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Produccion.fromSqliteMap(Map<String, Object?> map) {
    return Produccion(
      id: _idText(map['id']),
      animalId: _idText(map['animalId']),
      fecha: (map['fecha'] as String?) ?? '',
      turno: (map['turno'] as String?) ?? 'Mañana',
      litros: _doubleValue(map['litros']),
    );
  }

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'animalId': animalId,
      'fecha': fecha,
      'turno': turno,
      'litros': litros,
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

double _requiredDouble(Map<String, dynamic> map, String key) {
  final value = map[key];
  final parsed = value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');
  if (parsed != null && parsed.isFinite) return parsed;
  throw FormatException('El campo remoto "$key" no es un número válido.');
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

double _doubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}
