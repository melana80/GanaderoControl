import 'package:flutter_test/flutter_test.dart';
import 'package:ganadero_control/core/utils/formatters.dart';
import 'package:ganadero_control/core/utils/pdf_report.dart';
import 'package:ganadero_control/data/repositories/animal_repository.dart';
import 'package:ganadero_control/data/repositories/finanza_repository.dart';
import 'package:ganadero_control/domain/usecases.dart';
import 'package:ganadero_control/models/animal.dart';
import 'package:ganadero_control/models/finanza.dart';
import 'package:ganadero_control/models/produccion.dart';

class _FakeAnimalRepository implements AnimalRepository {
  final animales = <Animal>[];

  @override
  Future<String> add(Animal animal) async {
    animales.add(animal);
    return animales.length.toString();
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<List<Animal>> getAll() async => animales;

  @override
  Future<Animal?> getById(String id) async {
    for (final animal in animales) {
      if (animal.id == id) return animal;
    }
    return null;
  }

  @override
  Future<void> update(Animal animal) async {}
}

class _FakeFinanzaRepository implements FinanzaRepository {
  bool addCalled = false;

  @override
  Future<String> add(Finanza finanza) async {
    addCalled = true;
    return 'finanza-id';
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<Finanza?> getById(String id) async => null;

  @override
  Future<List<Finanza>> getAll() async => [];

  @override
  Future<void> update(Finanza finanza) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Formato de valores', () {
    test('money agrega separadores de miles', () {
      expect(money(0), r'$0');
      expect(money(1234), r'$1.234');
      expect(money(-9876543), r'-$9.876.543');
    });

    test('money conserva centavos con formato decimal local', () {
      expect(money(1.23), r'$1,23');
      expect(money(1234.56), r'$1.234,56');
      expect(money(-0.25), r'-$0,25');
      expect(money(999.999), r'$1.000');
    });

    test('oneDecimal usa un decimal', () {
      expect(oneDecimal(12.345), '12.3');
      expect(oneDecimal(7), '7.0');
    });

    test('fechas usan formato ISO y última semana', () {
      expect(todayStr(), matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      final dias = last7Days();
      expect(dias, hasLength(7));
      expect(dias.last.date, todayStr());
    });
  });

  group('Modelo Animal', () {
    test('toSqliteMap y fromSqliteMap conservan los datos', () {
      const original = Animal(
        id: '5',
        codigo: 'A-005',
        nombre: 'Luna',
        tipo: 'Leche',
        raza: 'Holstein',
        sexo: 'Hembra',
        fechaNacimiento: '2023-04-10',
        pesoActual: 420.5,
        madreNombre: 'Estrella',
        madreRaza: 'Holstein',
        padreNombre: 'Toro',
        padreRaza: 'Angus',
        fotoUri: '/fotos/luna.jpg',
        activo: true,
        estadoReproductivo: 'Ideal',
        partos: 2,
        motivoEstado: '',
      );

      final copia = Animal.fromSqliteMap(original.toSqliteMap());

      expect(copia.id, original.id);
      expect(copia.codigo, original.codigo);
      expect(copia.nombre, original.nombre);
      expect(copia.pesoActual, original.pesoActual);
      expect(copia.fotoUri, original.fotoUri);
      expect(copia.activo, isTrue);
      expect(copia.partos, original.partos);
    });

    test('fromMap interpreta snake_case, UUID, booleanos y timestamps', () {
      final animal = Animal.fromMap({
        'id': '6f4f2d68-3f6c-4f47-88dd-2f7fbb98c3a1',
        'finca_id': 'f4c8a9e2-20d7-4f5e-94d6-1d0f6d1e7b55',
        'codigo': 'A-006',
        'nombre': 'Perla',
        'tipo': 'Leche',
        'raza': 'Gyr',
        'sexo': 'Hembra',
        'fecha_nacimiento': '2024-01-15',
        'peso_actual_kg': '385.40',
        'madre_nombre': 'Luna',
        'madre_raza': 'Girolando',
        'padre_nombre': 'Furia',
        'padre_raza': 'Gyr',
        'foto_path': 'finca/animal/foto.jpg',
        'activo': false,
        'estado_reproductivo': 'Ideal',
        'partos': '1',
        'motivo_estado': '',
        'created_at': '2026-11-01T10:30:00Z',
        'updated_at': '2026-11-02T11:45:00Z',
      }, fotoUri: 'https://example.com/foto.jpg');

      expect(animal.fincaId, 'f4c8a9e2-20d7-4f5e-94d6-1d0f6d1e7b55');
      expect(animal.pesoActual, 385.4);
      expect(animal.activo, isFalse);
      expect(animal.partos, 1);
      expect(animal.fotoPath, 'finca/animal/foto.jpg');
      expect(animal.fotoUri, 'https://example.com/foto.jpg');
      expect(animal.createdAt?.isUtc, isTrue);
      expect(animal.updatedAt?.isUtc, isTrue);
    });

    test('fromMap no inventa valores si faltan campos remotos', () {
      expect(
        () => Animal.fromMap({
          'id': '6f4f2d68-3f6c-4f47-88dd-2f7fbb98c3a1',
          'finca_id': 'f4c8a9e2-20d7-4f5e-94d6-1d0f6d1e7b55',
        }),
        throwsFormatException,
      );
    });
  });

  group('Casos de uso de animales', () {
    test('rechaza código obligatorio', () async {
      final useCase = RegistrarAnimalUseCase(_FakeAnimalRepository());

      expect(
        useCase(const Animal(codigo: '', nombre: 'Luna')),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            'El código es obligatorio',
          ),
        ),
      );
    });

    test('rechaza nombre obligatorio', () async {
      final useCase = RegistrarAnimalUseCase(_FakeAnimalRepository());

      expect(
        useCase(const Animal(codigo: 'A-1', nombre: '')),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            'El nombre es obligatorio',
          ),
        ),
      );
    });

    test('rechaza peso negativo', () async {
      final useCase = RegistrarAnimalUseCase(_FakeAnimalRepository());

      expect(
        useCase(
          const Animal(
            codigo: 'A-1',
            nombre: 'Luna',
            raza: 'Holstein',
            fechaNacimiento: '2023-04-10',
            pesoActual: -1,
          ),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            'El peso no puede ser negativo',
          ),
        ),
      );
    });

    test('registra un animal válido', () async {
      final repo = _FakeAnimalRepository();
      final useCase = RegistrarAnimalUseCase(repo);

      await useCase(
        const Animal(
          codigo: 'A-1',
          nombre: 'Luna',
          raza: 'Holstein',
          fechaNacimiento: '2023-04-10',
        ),
      );

      expect(repo.animales, hasLength(1));
      expect(repo.animales.first.codigo, 'A-1');
    });
  });

  test(
    'Finanzas rechaza categoría vacía sin guardar datos inventados',
    () async {
      final repository = _FakeFinanzaRepository();
      final useCase = RegistrarFinanzaUseCase(repository);

      await expectLater(
        useCase(
          const Finanza(
            fecha: '2026-10-18',
            tipo: 'Ingreso',
            categoria: '',
            monto: 10,
          ),
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.message,
            'message',
            'La categoría es obligatoria',
          ),
        ),
      );
      expect(repository.addCalled, isFalse);
    },
  );

  group('Reporte PDF', () {
    test('genera un documento con las tres secciones', () async {
      final bytes = await ReportePdf.generar(
        const [
          Animal(
            id: 'animal-1',
            codigo: 'A-1',
            nombre: 'Luna',
            raza: 'Holstein',
            tipo: 'Leche',
            pesoActual: 420,
          ),
        ],
        const [
          Produccion(
            id: 'produccion-1',
            animalId: 'animal-1',
            fecha: '2026-10-18',
            turno: 'Mañana',
            litros: 12.5,
          ),
        ],
        const [
          Finanza(
            fecha: '2026-10-18',
            tipo: 'Ingreso',
            categoria: 'Leche',
            monto: 100,
          ),
          Finanza(
            fecha: '2026-10-18',
            tipo: 'Gasto',
            categoria: 'Alimento',
            monto: 40,
          ),
        ],
      );

      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
    });
  });
}
