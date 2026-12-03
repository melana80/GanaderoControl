class Animal {
  final String id;
  final String fincaId;
  final String codigo;
  final String nombre;
  final String tipo;
  final String raza;
  final String sexo;
  final String fechaNacimiento;
  final double pesoActual;
  final String madreNombre;
  final String madreRaza;
  final String padreNombre;
  final String padreRaza;
  final String? fotoPath;
  final String? fotoUri;
  final String? fotoError;
  final bool activo;
  final String estadoReproductivo;
  final int partos;
  final String motivoEstado;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Animal({
    this.id = '',
    this.fincaId = '',
    this.codigo = '',
    this.nombre = '',
    this.tipo = 'Mixto',
    this.raza = '',
    this.sexo = 'Hembra',
    this.fechaNacimiento = '',
    this.pesoActual = 0.0,
    this.madreNombre = '',
    this.madreRaza = '',
    this.padreNombre = '',
    this.padreRaza = '',
    this.fotoPath,
    this.fotoUri,
    this.fotoError,
    this.activo = true,
    this.estadoReproductivo = 'Ideal',
    this.partos = 0,
    this.motivoEstado = '',
    this.createdAt,
    this.updatedAt,
  });

  factory Animal.fromMap(
    Map<String, dynamic> map, {
    String? fotoUri,
    String? fotoError,
  }) {
    return Animal(
      id: _requiredText(map, 'id'),
      fincaId: _requiredText(map, 'finca_id'),
      codigo: _requiredText(map, 'codigo'),
      nombre: _requiredText(map, 'nombre'),
      tipo: _requiredText(map, 'tipo'),
      raza: _requiredText(map, 'raza'),
      sexo: _requiredText(map, 'sexo'),
      fechaNacimiento: _requiredDateText(map, 'fecha_nacimiento'),
      pesoActual: _requiredDouble(map, 'peso_actual_kg'),
      madreNombre: _requiredText(map, 'madre_nombre'),
      madreRaza: _requiredText(map, 'madre_raza'),
      padreNombre: _requiredText(map, 'padre_nombre'),
      padreRaza: _requiredText(map, 'padre_raza'),
      fotoPath: map['foto_path'] as String?,
      fotoUri: fotoUri,
      fotoError: fotoError,
      activo: _requiredBool(map, 'activo'),
      estadoReproductivo: _requiredText(map, 'estado_reproductivo'),
      partos: _requiredInt(map, 'partos'),
      motivoEstado: _requiredText(map, 'motivo_estado'),
      createdAt: _dateTimeValue(map['created_at']),
      updatedAt: _dateTimeValue(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'finca_id': fincaId,
      'codigo': codigo,
      'nombre': nombre,
      'tipo': tipo,
      'raza': raza,
      'sexo': sexo,
      'fecha_nacimiento': fechaNacimiento,
      'peso_actual_kg': pesoActual,
      'madre_nombre': madreNombre,
      'madre_raza': madreRaza,
      'padre_nombre': padreNombre,
      'padre_raza': padreRaza,
      'foto_path': fotoPath,
      'activo': activo,
      'estado_reproductivo': estadoReproductivo,
      'partos': partos,
      'motivo_estado': motivoEstado,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Animal.fromSqliteMap(Map<String, Object?> map) {
    return Animal(
      id: _idText(map['id']),
      codigo: (map['codigo'] as String?) ?? '',
      nombre: (map['nombre'] as String?) ?? '',
      tipo: (map['tipo'] as String?) ?? 'Mixto',
      raza: (map['raza'] as String?) ?? '',
      sexo: (map['sexo'] as String?) ?? 'Hembra',
      fechaNacimiento: (map['fechaNacimiento'] as String?) ?? '',
      pesoActual: _doubleValue(map['pesoActual']),
      madreNombre: (map['madreNombre'] as String?) ?? '',
      madreRaza: (map['madreRaza'] as String?) ?? '',
      padreNombre: (map['padreNombre'] as String?) ?? '',
      padreRaza: (map['padreRaza'] as String?) ?? '',
      fotoPath: map['fotoPath'] as String?,
      fotoUri: map['fotoUri'] as String?,
      activo: _localBool(map['activo']),
      estadoReproductivo: (map['estadoReproductivo'] as String?) ?? 'Ideal',
      partos: _intValue(map['partos']),
      motivoEstado: (map['motivoEstado'] as String?) ?? '',
    );
  }

  Map<String, Object?> toSqliteMap() {
    return {
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'tipo': tipo,
      'raza': raza,
      'sexo': sexo,
      'fechaNacimiento': fechaNacimiento,
      'pesoActual': pesoActual,
      'madreNombre': madreNombre,
      'madreRaza': madreRaza,
      'padreNombre': padreNombre,
      'padreRaza': padreRaza,
      'fotoUri': fotoUri,
      'activo': activo ? 1 : 0,
      'estadoReproductivo': estadoReproductivo,
      'partos': partos,
      'motivoEstado': motivoEstado,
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

int _requiredInt(Map<String, dynamic> map, String key) {
  final value = map[key];
  final parsed = value is num
      ? value.toInt()
      : int.tryParse(value?.toString() ?? '');
  if (parsed != null && (value is! num || parsed == value)) return parsed;
  throw FormatException('El campo remoto "$key" no es un entero válido.');
}

bool _requiredBool(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is bool) return value;
  throw FormatException('El campo remoto "$key" no es booleano.');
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

int _intValue(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

bool _localBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value == 1;
  return true;
}
