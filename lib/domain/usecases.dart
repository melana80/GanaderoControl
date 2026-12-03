import '../data/repositories/animal_repository.dart';
import '../data/repositories/finanza_repository.dart';
import '../data/repositories/produccion_repository.dart';
import '../data/repositories/vacuna_repository.dart';
import '../models/animal.dart';
import '../models/finanza.dart';
import '../models/produccion.dart';
import '../models/vacuna.dart';

class ValidationException implements Exception {
  const ValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RegistrarAnimalUseCase {
  RegistrarAnimalUseCase(this._repository);

  final AnimalRepository _repository;

  Future<void> call(Animal animal) async {
    _validarAnimal(animal);
    await _repository.add(animal);
  }
}

class ActualizarAnimalUseCase {
  ActualizarAnimalUseCase(this._repository);

  final AnimalRepository _repository;

  Future<void> call(Animal animal) async {
    if (animal.id.trim().isEmpty) {
      throw const ValidationException('Animal inválido');
    }
    _validarAnimal(animal);
    await _repository.update(animal);
  }
}

class RegistrarProduccionUseCase {
  RegistrarProduccionUseCase(this._repository);

  final ProduccionRepository _repository;

  Future<void> call(Produccion produccion) async {
    if (produccion.animalId.trim().isEmpty) {
      throw const ValidationException('Debe seleccionar un animal');
    }
    if (produccion.fecha.trim().isEmpty) {
      throw const ValidationException('La fecha es obligatoria');
    }
    final fecha = DateTime.tryParse(produccion.fecha);
    if (fecha == null) {
      throw const ValidationException('La fecha no es válida');
    }
    if (_esFechaFutura(fecha)) {
      throw const ValidationException('La fecha no puede ser futura');
    }
    if (produccion.turno != 'Mañana' && produccion.turno != 'Tarde') {
      throw const ValidationException('El turno seleccionado no es válido');
    }
    if (produccion.litros <= 0) {
      throw const ValidationException('Los litros deben ser mayores a 0');
    }
    await _repository.add(produccion);
  }
}

class RegistrarVacunaUseCase {
  RegistrarVacunaUseCase(this._repository);

  final VacunaRepository _repository;

  Future<void> call(Vacuna vacuna) async {
    if (vacuna.animalId.trim().isEmpty) {
      throw const ValidationException('Debe seleccionar un animal');
    }
    if (vacuna.tipo.trim().isEmpty) {
      throw const ValidationException('El tipo de vacuna es obligatorio');
    }
    if (vacuna.fechaAplicacion.trim().isEmpty) {
      throw const ValidationException('La fecha de aplicación es obligatoria');
    }
    final aplicacion = DateTime.tryParse(vacuna.fechaAplicacion);
    if (aplicacion == null) {
      throw const ValidationException('La fecha de aplicación no es válida');
    }
    if (_esFechaFutura(aplicacion)) {
      throw const ValidationException(
        'La fecha de aplicación no puede ser futura',
      );
    }
    if (vacuna.proximaFecha.trim().isNotEmpty) {
      final proxima = DateTime.tryParse(vacuna.proximaFecha);
      if (proxima == null) {
        throw const ValidationException(
          'La fecha de la próxima dosis no es válida',
        );
      }
      if (proxima.isBefore(aplicacion)) {
        throw const ValidationException(
          'La próxima dosis no puede ser anterior a la aplicación',
        );
      }
    }
    await _repository.add(vacuna);
  }
}

class RegistrarFinanzaUseCase {
  RegistrarFinanzaUseCase(this._repository);

  final FinanzaRepository _repository;

  Future<void> call(Finanza finanza) async {
    if (finanza.tipo != 'Ingreso' && finanza.tipo != 'Gasto') {
      throw const ValidationException('El tipo de movimiento no es válido');
    }
    if (finanza.categoria.trim().isEmpty) {
      throw const ValidationException('La categoría es obligatoria');
    }
    if (finanza.fecha.trim().isEmpty) {
      throw const ValidationException('La fecha es obligatoria');
    }
    final fecha = DateTime.tryParse(finanza.fecha);
    if (fecha == null) {
      throw const ValidationException('La fecha no es válida');
    }
    if (_esFechaFutura(fecha)) {
      throw const ValidationException('La fecha no puede ser futura');
    }
    if (finanza.monto <= 0) {
      throw const ValidationException('El monto debe ser mayor a 0');
    }
    await _repository.add(finanza);
  }
}

void _validarAnimal(Animal animal) {
  if (animal.codigo.trim().isEmpty) {
    throw const ValidationException('El código es obligatorio');
  }
  if (animal.nombre.trim().isEmpty) {
    throw const ValidationException('El nombre es obligatorio');
  }
  if (animal.raza.trim().isEmpty) {
    throw const ValidationException('La raza es obligatoria');
  }
  if (animal.fechaNacimiento.trim().isEmpty) {
    throw const ValidationException('La fecha de nacimiento es obligatoria');
  }
  final fecha = DateTime.tryParse(animal.fechaNacimiento);
  if (fecha == null) {
    throw const ValidationException('La fecha de nacimiento no es válida');
  }
  if (_esFechaFutura(fecha)) {
    throw const ValidationException(
      'La fecha de nacimiento no puede ser futura',
    );
  }
  if (animal.pesoActual < 0) {
    throw const ValidationException('El peso no puede ser negativo');
  }
  if (animal.partos < 0) {
    throw const ValidationException(
      'El número de partos no puede ser negativo',
    );
  }
}

bool _esFechaFutura(DateTime fecha) {
  final ahora = DateTime.now();
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final dia = DateTime(fecha.year, fecha.month, fecha.day);
  return dia.isAfter(hoy);
}
