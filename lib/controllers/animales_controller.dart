import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/animal_repository.dart';
import '../domain/usecases.dart';
import '../models/animal.dart';
import 'ui_event.dart';

sealed class AnimalesState {
  const AnimalesState();
}

class AnimalesLoading extends AnimalesState {
  const AnimalesLoading();
}

class AnimalesError extends AnimalesState {
  final String message;

  const AnimalesError(this.message);
}

class AnimalesSuccess extends AnimalesState {
  final List<Animal> animales;
  final Animal? animalPorEliminar;

  const AnimalesSuccess(this.animales, [this.animalPorEliminar]);
}

class AnimalesController extends ChangeNotifier {
  AnimalesController({
    required AnimalRepository animalRepository,
    required RegistrarAnimalUseCase registrarAnimal,
    required ActualizarAnimalUseCase actualizarAnimal,
    required DataChangeNotifier dataChanges,
  }) : _animalRepository = animalRepository,
       _registrarAnimal = registrarAnimal,
       _actualizarAnimal = actualizarAnimal {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final AnimalRepository _animalRepository;
  final RegistrarAnimalUseCase _registrarAnimal;
  final ActualizarAnimalUseCase _actualizarAnimal;

  final StreamController<UiEvent> _events =
      StreamController<UiEvent>.broadcast();
  Stream<UiEvent> get events => _events.stream;

  StreamSubscription<void>? _subscription;
  AnimalesState _state = const AnimalesLoading();
  List<Animal> _animales = const [];
  Animal? _porEliminar;
  bool _disposed = false;

  AnimalesState get state => _state;

  Future<void> retry() {
    _state = const AnimalesLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final animales = await _animalRepository.getAll();
      if (_disposed) return;
      _animales = animales;
      _state = AnimalesSuccess(animales, _porEliminar);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = AnimalesError(errorMessage(e, 'Error al cargar los animales'));
      notifyListeners();
    }
  }

  Future<void> addAnimal(Animal animal) async {
    try {
      await _registrarAnimal(animal);
      _events.add(const UiEvent.success('Animal registrado exitosamente'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al agregar animal')));
    }
  }

  Future<void> updateAnimal(Animal animal) async {
    try {
      await _actualizarAnimal(animal);
      _events.add(const UiEvent.success('Animal actualizado'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al actualizar animal')));
    }
  }

  void pedirEliminar(Animal animal) {
    _porEliminar = animal;
    _publish();
  }

  void cancelarEliminar() {
    _porEliminar = null;
    _publish();
  }

  Future<void> confirmarEliminar() async {
    final animal = _porEliminar;
    if (animal == null) return;
    try {
      await _animalRepository.delete(animal.id);
      _porEliminar = null;
      _publish();
      _events.add(const UiEvent.success('Eliminado de forma exitosa'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al eliminar animal')));
    }
  }

  void _publish() {
    _state = AnimalesSuccess(_animales, _porEliminar);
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
