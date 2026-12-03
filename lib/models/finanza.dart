class Finanza {
  final String id;
  final String fincaId;
  final String fecha;
  final String tipo;
  final String categoria;
  final double monto;
  final String descripcion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Finanza({
    this.id = '',
    this.fincaId = '',
    this.fecha = '',
    this.tipo = 'Ingreso',
    this.categoria = '',
    this.monto = 0.0,
    this.descripcion = '',
    this.createdAt,
    this.updatedAt,
  });

  factory Finanza.fromMap(Map<String, dynamic> map) {
    return Finanza(
      id: _requiredText(map, 'id'),
      fincaId: _requiredText(map, 'finca_id'),
      fecha: _requiredDateText(map, 'fecha'),
      tipo: _requiredText(map, 'tipo'),
      categoria: _requiredText(map, 'categoria'),
      monto: _requiredDouble(map, 'monto'),
      descripcion: _requiredText(map, 'descripcion'),
      createdAt: _dateTimeValue(map['created_at']),
      updatedAt: _dateTimeValue(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'finca_id': fincaId,
      'fecha': fecha,
      'tipo': tipo,
      'categoria': categoria.trim(),
      'monto': monto,
      'descripcion': descripcion,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Finanza.fromSqliteMap(Map<String, Object?> map) {
    return Finanza(
      id: _idText(map['id']),
      fecha: (map['fecha'] as String?) ?? '',
      tipo: (map['tipo'] as String?) ?? 'Ingreso',
      categoria: (map['categoria'] as String?) ?? '',
      monto: _doubleValue(map['monto']),
      descripcion: (map['descripcion'] as String?) ?? '',
    );
  }

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'fecha': fecha,
      'tipo': tipo,
      'categoria': categoria,
      'monto': monto,
      'descripcion': descripcion,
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
