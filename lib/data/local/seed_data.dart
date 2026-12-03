import 'package:sqflite/sqflite.dart';

import '../../models/animal.dart';
import '../../models/finanza.dart';
import '../../models/produccion.dart';
import '../../models/vacuna.dart';

class SeedData {
  SeedData._();

  static const double _precioLitro = 0.65;
  static const double _precioKgTernero = 1.40;
  static const String _inicio = '2026-10-01';
  static const String _ancla = '2026-10-18';
  static const int _dias = 18;

  static Future<void> poblar(Database db) async {
    final inicio = DateTime.parse(_inicio);
    final ancla = DateTime.parse(_ancla);
    final fechas = List<String>.generate(
      _dias,
      (i) => _formatDate(inicio.add(Duration(days: i))),
    );

    String haceMeses(int meses) {
      final fecha = DateTime(ancla.year, ancla.month - meses, ancla.day);
      return _formatDate(fecha);
    }

    final idsVacas = <String>[];
    final idsTerneras = <String>[];
    final idsToros = <String>[];

    const girolando = [
      'Luna',
      'Estrella',
      'Perla',
      'Aurora',
      'Estela',
      'Alba',
      'Brisa',
      'Coral',
      'Dalia',
      'Azul',
      'Sol',
      'Rocío',
      'Maya',
      'Oliva',
      'Duna',
      'Nácar',
    ];
    const gyr = ['Gauri', 'Indu', 'Kamala', 'Sita'];
    const descarte = {'Coral', 'Dalia', 'Sita', 'Indu'};
    const gestion = {'Aurora', 'Estela', 'Alba', 'Gauri'};

    String estadoDe(String nombre) {
      if (descarte.contains(nombre)) return 'Descarte';
      if (gestion.contains(nombre)) return 'En gestión';
      return 'Ideal';
    }

    int partosDe(int i) {
      final value = (3 + (i % 5) - 1) - (i % 2);
      return value.clamp(1, 5).toInt();
    }

    Future<String> insertAnimal(Animal animal) async {
      final map = animal.toSqliteMap()..remove('id');
      final id = await db.insert('animales', map);
      return id.toString();
    }

    for (var i = 0; i < girolando.length; i++) {
      final nombre = girolando[i];
      final edadAnios = 3 + (i % 5);
      idsVacas.add(
        await insertAnimal(
          Animal(
            codigo: 'VAC-${(i + 1).toString().padLeft(3, '0')}',
            nombre: nombre,
            tipo: 'Leche',
            raza: 'Girolando',
            sexo: 'Hembra',
            fechaNacimiento: haceMeses(edadAnios * 12 + (i % 7)),
            pesoActual: 455.0 + (i % 6) * 12.0,
            madreNombre: 'M-${100 + i}',
            padreNombre: 'Bravo',
            padreRaza: 'Girolando',
            estadoReproductivo: estadoDe(nombre),
            partos: partosDe(i),
          ),
        ),
      );
    }

    for (var i = 0; i < gyr.length; i++) {
      final nombre = gyr[i];
      final edadAnios = 3 + (i % 5);
      idsVacas.add(
        await insertAnimal(
          Animal(
            codigo:
                'VAC-${(girolando.length + i + 1).toString().padLeft(3, '0')}',
            nombre: nombre,
            tipo: 'Leche',
            raza: 'Gyr',
            sexo: 'Hembra',
            fechaNacimiento: haceMeses(edadAnios * 12 + (i % 7)),
            pesoActual: 425.0 + (i % 5) * 11.0,
            madreNombre: 'G-${200 + i}',
            padreNombre: 'Furia',
            padreRaza: 'Gyr',
            estadoReproductivo: estadoDe(nombre),
            partos: partosDe(i + 16),
          ),
        ),
      );
    }

    const terneras = [
      _Ternera('Chispita', 'Girolando', 2, 65.0),
      _Ternera('Nube', 'Gyr', 4, 85.0),
      _Ternera('Perlita', 'Girolando', 6, 125.0),
      _Ternera('Estrellita', 'Gyr', 3, 75.0),
      _Ternera('Miel', 'Girolando', 8, 160.0),
    ];
    for (var i = 0; i < terneras.length; i++) {
      final t = terneras[i];
      idsTerneras.add(
        await insertAnimal(
          Animal(
            codigo: 'CRI-${(i + 1).toString().padLeft(3, '0')}',
            nombre: t.nombre,
            tipo: 'Leche',
            raza: t.raza,
            sexo: 'Hembra',
            fechaNacimiento: haceMeses(t.meses),
            pesoActual: t.peso,
            madreNombre: 'Luna',
            padreNombre: 'Bravo',
            padreRaza: 'Girolando',
            activo: false,
            estadoReproductivo: 'Ideal',
            partos: 0,
            motivoEstado: 'En crecimiento',
          ),
        ),
      );
    }

    const terneros = [
      _Ternero('Relámpago Jr.', 'Girolando', 8, 180.0, 4),
      _Ternero('Canelo', 'Gyr', 10, 210.0, 6),
      _Ternero('Pintado', 'Girolando', 7, 165.0, 9),
      _Ternero('Trueno', 'Gyr', 12, 250.0, 12),
      _Ternero('Copito', 'Girolando', 9, 195.0, 15),
    ];
    final ventas = <_Venta>[];
    for (var i = 0; i < terneros.length; i++) {
      final t = terneros[i];
      await insertAnimal(
        Animal(
          codigo: 'VEN-${(i + 1).toString().padLeft(3, '0')}',
          nombre: t.nombre,
          tipo: 'Carne',
          raza: t.raza,
          sexo: 'Macho',
          fechaNacimiento: haceMeses(t.meses),
          pesoActual: t.peso,
          madreNombre: 'Estrella',
          padreNombre: 'Bravo',
          padreRaza: 'Girolando',
          activo: false,
          estadoReproductivo: 'Ideal',
          partos: 0,
          motivoEstado: 'Vendido',
        ),
      );
      ventas.add(
        _Venta(
          'Venta del ternero ${t.nombre} (macho)',
          _redondear1(t.peso * _precioKgTernero),
          t.diaVenta,
        ),
      );
    }

    final toros = [
      const _Toro('Bravo', 'Girolando', 'Ideal', '2021-06-12', 835.0),
      const _Toro('Furia', 'Gyr', 'Descarte', '2020-09-03', 760.0),
    ];
    for (var i = 0; i < toros.length; i++) {
      final t = toros[i];
      idsToros.add(
        await insertAnimal(
          Animal(
            codigo: 'TOR-${(i + 1).toString().padLeft(3, '0')}',
            nombre: t.nombre,
            tipo: 'Carne',
            raza: t.raza,
            sexo: 'Macho',
            fechaNacimiento: t.fechaNacimiento,
            pesoActual: t.peso,
            madreNombre: 'Selva',
            padreNombre: 'Campeón',
            padreRaza: t.raza,
            estadoReproductivo: t.estado,
          ),
        ),
      );
    }

    final litrosPorDia = List<double>.filled(_dias, 0.0);
    final producciones = <Map<String, Object?>>[];

    for (var idx = 0; idx < idsVacas.length; idx++) {
      final base = 8.0 + (idx % 5);
      for (var d = 0; d < _dias; d++) {
        final variacion = (((d * 3 + idx) % 3) - 1) * 0.4;
        final totalDia = (base + variacion).clamp(8.0, 12.0).toDouble();
        final manana = _redondear1(totalDia * 0.55);
        final tarde = _redondear1(totalDia - manana);
        producciones.add(
          Produccion(
            animalId: idsVacas[idx],
            fecha: fechas[d],
            turno: 'Mañana',
            litros: manana,
          ).toSqliteMap()..remove('id'),
        );
        producciones.add(
          Produccion(
            animalId: idsVacas[idx],
            fecha: fechas[d],
            turno: 'Tarde',
            litros: tarde,
          ).toSqliteMap()..remove('id'),
        );
        litrosPorDia[d] += manana + tarde;
      }
    }

    final produccionBatch = db.batch();
    for (final p in producciones) {
      produccionBatch.insert('producciones', p);
    }
    await produccionBatch.commit(noResult: true);

    final vacunas = <Map<String, Object?>>[];
    for (final id in idsVacas) {
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Fiebre aftosa',
          fechaAplicacion: '2026-10-03',
          proximaFecha: '2027-10-03',
        ).toSqliteMap()..remove('id'),
      );
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Clostridiosis 8-valente',
          fechaAplicacion: '2026-10-07',
          proximaFecha: '2027-10-07',
        ).toSqliteMap()..remove('id'),
      );
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Respiratoria (IBR/PI3/BVD)',
          fechaAplicacion: '2026-10-12',
          proximaFecha: '2027-04-12',
        ).toSqliteMap()..remove('id'),
      );
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Leptospirosis',
          fechaAplicacion: '2026-10-16',
          proximaFecha: '2027-04-16',
        ).toSqliteMap()..remove('id'),
      );
    }
    for (final id in idsToros) {
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Fiebre aftosa',
          fechaAplicacion: '2026-10-03',
          proximaFecha: '2027-10-03',
        ).toSqliteMap()..remove('id'),
      );
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Rabia',
          fechaAplicacion: '2026-10-04',
          proximaFecha: '2027-10-04',
        ).toSqliteMap()..remove('id'),
      );
    }
    for (final id in idsTerneras) {
      vacunas.add(
        Vacuna(
          animalId: id,
          tipo: 'Clostridiosis (primer esquema)',
          fechaAplicacion: '2026-10-10',
          proximaFecha: '2026-11-10',
        ).toSqliteMap()..remove('id'),
      );
    }

    final vacunaBatch = db.batch();
    for (final v in vacunas) {
      vacunaBatch.insert('vacunas', v);
    }
    await vacunaBatch.commit(noResult: true);

    final finanzas = <Map<String, Object?>>[];

    for (var d = 0; d < _dias; d++) {
      final litros = _redondear1(litrosPorDia[d]);
      finanzas.add(
        Finanza(
          fecha: fechas[d],
          tipo: 'Ingreso',
          categoria: 'Venta de leche',
          monto: _redondear1(litros * _precioLitro),
          descripcion: 'Venta de $litros L del día',
        ).toSqliteMap()..remove('id'),
      );
    }

    for (final venta in ventas) {
      finanzas.add(
        Finanza(
          fecha: fechas[venta.diaVenta],
          tipo: 'Ingreso',
          categoria: 'Venta de ganado',
          monto: venta.monto,
          descripcion: venta.descripcion,
        ).toSqliteMap()..remove('id'),
      );
    }

    const vitaminas = [
      [0, 65.0],
      [5, 60.0],
      [10, 72.0],
      [15, 68.0],
    ];
    for (final item in vitaminas) {
      finanzas.add(
        Finanza(
          fecha: fechas[item[0] as int],
          tipo: 'Gasto',
          categoria: 'Vitaminas',
          monto: item[1] as double,
          descripcion: 'Vitaminas A-D-E y B12 (hato)',
        ).toSqliteMap()..remove('id'),
      );
    }

    const desparasitacion = [
      [2, 95.0],
      [16, 88.0],
    ];
    for (final item in desparasitacion) {
      finanzas.add(
        Finanza(
          fecha: fechas[item[0] as int],
          tipo: 'Gasto',
          categoria: 'Desparasitación',
          monto: item[1] as double,
          descripcion: 'Ivermectina + Levamisol (hato)',
        ).toSqliteMap()..remove('id'),
      );
    }

    const alimento = [
      [4, 260.0],
      [9, 245.0],
      [14, 255.0],
    ];
    for (final item in alimento) {
      finanzas.add(
        Finanza(
          fecha: fechas[item[0] as int],
          tipo: 'Gasto',
          categoria: 'Alimento',
          monto: item[1] as double,
          descripcion: 'Concentrado 18% y sal mineral',
        ).toSqliteMap()..remove('id'),
      );
    }

    final finanzaBatch = db.batch();
    for (final f in finanzas) {
      finanzaBatch.insert('finanzas', f);
    }
    await finanzaBatch.commit(noResult: true);
  }

  static double _redondear1(double valor) => (valor * 10).round() / 10;

  static String _formatDate(DateTime c) {
    final y = c.year.toString().padLeft(4, '0');
    final m = c.month.toString().padLeft(2, '0');
    final d = c.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class _Ternera {
  final String nombre;
  final String raza;
  final int meses;
  final double peso;

  const _Ternera(this.nombre, this.raza, this.meses, this.peso);
}

class _Ternero {
  final String nombre;
  final String raza;
  final int meses;
  final double peso;
  final int diaVenta;

  const _Ternero(this.nombre, this.raza, this.meses, this.peso, this.diaVenta);
}

class _Venta {
  final String descripcion;
  final double monto;
  final int diaVenta;

  const _Venta(this.descripcion, this.monto, this.diaVenta);
}

class _Toro {
  final String nombre;
  final String raza;
  final String estado;
  final String fechaNacimiento;
  final double peso;

  const _Toro(
    this.nombre,
    this.raza,
    this.estado,
    this.fechaNacimiento,
    this.peso,
  );
}
