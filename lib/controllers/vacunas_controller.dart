import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/animal_repository.dart';
import '../data/repositories/vacuna_repository.dart';
import '../domain/usecases.dart';
import '../models/animal.dart';
import '../models/vacuna.dart';
import 'ui_event.dart';

sealed class VacunasState {
  const VacunasState();
}

class VacunasLoading extends VacunasState {
  const VacunasLoading();
}

class VacunasError extends VacunasState {
  final String message;

  const VacunasError(this.message);
}

class VacunasSuccess extends VacunasState {
  final List<Vacuna> vacunas;
  final List<Animal> animales;
  final Vacuna? porEliminar;

  const VacunasSuccess(this.vacunas, this.animales, [this.porEliminar]);
}

class VacunasController extends ChangeNotifier {
  VacunasController({
    required VacunaRepository vacunaRepository,
    required AnimalRepository animalRepository,
    required RegistrarVacunaUseCase registrarVacuna,
    required DataChangeNotifier dataChanges,
  }) : _vacunaRepository = vacunaRepository,
       _animalRepository = animalRepository,
       _registrarVacuna = registrarVacuna {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final VacunaRepository _vacunaRepository;
  final AnimalRepository _animalRepository;
  final RegistrarVacunaUseCase _registrarVacuna;

  final StreamController<UiEvent> _events =
      StreamController<UiEvent>.broadcast();
  Stream<UiEvent> get events => _events.stream;

  StreamSubscription<void>? _subscription;
  VacunasState _state = const VacunasLoading();
  List<Vacuna> _vacunas = const [];
  List<Animal> _animales = const [];
  Vacuna? _porEliminar;
  bool _disposed = false;

  VacunasState get state => _state;

  Future<void> retry() {
    _state = const VacunasLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final vacunasFuture = _vacunaRepository.getAll();
      final animalesFuture = _animalRepository.getAll();
      final vacunas = await vacunasFuture;
      final animales = await animalesFuture;
      if (_disposed) return;
      _vacunas = vacunas;
      _animales = animales;
      _state = VacunasSuccess(vacunas, animales, _porEliminar);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = VacunasError(errorMessage(e, 'Error al cargar las vacunas'));
      notifyListeners();
    }
  }

  Future<void> addVacuna(Vacuna vacuna) async {
    try {
      await _registrarVacuna(vacuna);
      _events.add(const UiEvent.success('Vacuna registrada'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al guardar vacuna')));
    }
  }

  Future<void> updateVacuna(Vacuna vacuna) async {
    try {
      await _vacunaRepository.update(vacuna);
      _events.add(const UiEvent.success('Vacuna actualizada'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al actualizar vacuna')));
    }
  }

  void pedirEliminar(Vacuna vacuna) {
    _porEliminar = vacuna;
    _publish();
  }

  void cancelarEliminar() {
    _porEliminar = null;
    _publish();
  }

  Future<void> confirmarEliminar() async {
    final vacuna = _porEliminar;
    if (vacuna == null) return;
    try {
      await _vacunaRepository.delete(vacuna.id);
      _porEliminar = null;
      _publish();
      _events.add(const UiEvent.success('Eliminado de forma exitosa'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al eliminar vacuna')));
    }
  }

  void _publish() {
    _state = VacunasSuccess(_vacunas, _animales, _porEliminar);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _events.close();
    super.dispose();
  }
}
