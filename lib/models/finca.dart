class Finca {
  const Finca({
    required this.id,
    required this.nombre,
    required this.pais,
    required this.moneda,
    this.areaHectareas,
    this.direccion,
    this.municipio,
    this.departamento,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String nombre;
  final String pais;
  final String moneda;
  final double? areaHectareas;
  final String? direccion;
  final String? municipio;
  final String? departamento;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Finca.fromMap(Map<String, dynamic> map) {
    return Finca(
      id: _requiredText(map, 'id'),
      nombre: _requiredText(map, 'nombre'),
      pais: _requiredText(map, 'pais'),
      moneda: _requiredText(map, 'moneda'),
      areaHectareas: _nullableDouble(map, 'area_hectareas'),
      direccion: map['direccion'] as String?,
      municipio: map['municipio'] as String?,
      departamento: map['departamento'] as String?,
      createdAt: _dateTimeValue(map['created_at']),
      updatedAt: _dateTimeValue(map['updated_at']),
    );
  }
}

String _requiredText(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('El campo remoto "$key" no es texto válido.');
}

double? _nullableDouble(Map<String, dynamic> map, String key) {
  final value = map[key];
  if (value == null) return null;
  final parsed = value is num
      ? value.toDouble()
      : double.tryParse(value.toString());
  if (parsed != null && parsed.isFinite) return parsed;
  throw FormatException('El campo remoto "$key" no es un número válido.');
}

DateTime? _dateTimeValue(Object? value) {
  if (value is DateTime) return value;
  final text = value?.toString();
  if (text == null || text.isEmpty) return null;
  return DateTime.tryParse(text);
}
