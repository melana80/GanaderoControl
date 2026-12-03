import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'seed_data.dart';

class AppDatabase {
  AppDatabase({String? fileName})
    : _fileName = fileName ?? 'ganadero_database.db';

  final String _fileName;
  Database? _db;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  void notifyChanged() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await SeedData.poblar(db);
      },
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE `animales` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        `codigo` TEXT NOT NULL,
        `nombre` TEXT NOT NULL,
        `tipo` TEXT NOT NULL,
        `raza` TEXT NOT NULL,
        `sexo` TEXT NOT NULL,
        `fechaNacimiento` TEXT NOT NULL,
        `pesoActual` REAL NOT NULL,
        `madreNombre` TEXT NOT NULL,
        `madreRaza` TEXT NOT NULL,
        `padreNombre` TEXT NOT NULL,
        `padreRaza` TEXT NOT NULL,
        `fotoUri` TEXT,
        `activo` INTEGER NOT NULL,
        `estadoReproductivo` TEXT NOT NULL DEFAULT 'Ideal',
        `partos` INTEGER NOT NULL DEFAULT 0,
        `motivoEstado` TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE `producciones` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        `animalId` INTEGER NOT NULL,
        `fecha` TEXT NOT NULL,
        `turno` TEXT NOT NULL,
        `litros` REAL NOT NULL,
        FOREIGN KEY(`animalId`) REFERENCES `animales`(`id`)
          ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX `index_producciones_animalId` ON `producciones` (`animalId`)',
    );

    await db.execute('''
      CREATE TABLE `vacunas` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        `animalId` INTEGER NOT NULL,
        `tipo` TEXT NOT NULL,
        `fechaAplicacion` TEXT NOT NULL,
        `proximaFecha` TEXT NOT NULL,
        FOREIGN KEY(`animalId`) REFERENCES `animales`(`id`)
          ON UPDATE NO ACTION ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX `index_vacunas_animalId` ON `vacunas` (`animalId`)',
    );

    await db.execute('''
      CREATE TABLE `finanzas` (
        `id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        `fecha` TEXT NOT NULL,
        `tipo` TEXT NOT NULL,
        `categoria` TEXT NOT NULL,
        `monto` REAL NOT NULL,
        `descripcion` TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      try {
        await db.execute(
          "ALTER TABLE `animales` ADD COLUMN `estadoReproductivo` TEXT NOT NULL DEFAULT 'Ideal'",
        );
      } catch (_) {}
    }
    if (oldVersion < 4) {
      try {
        await db.execute(
          'ALTER TABLE `animales` ADD COLUMN `partos` INTEGER NOT NULL DEFAULT 0',
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE `animales` ADD COLUMN `motivoEstado` TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
    await _changes.close();
  }
}
