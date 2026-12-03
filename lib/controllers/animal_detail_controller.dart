import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/animal_repository.dart';
import '../data/repositories/produccion_repository.dart';
import '../domain/usecases.dart';
import '../models/animal.dart';
import '../models/produccion.dart';
import 'ui_event.dart';

sealed class AnimalDetailState {
  const AnimalDetailState();
}

class AnimalDetailLoading extends AnimalDetailState {
  const AnimalDetailLoading();
}

class AnimalDetailNotFound extends AnimalDetailState {
  const AnimalDetailNotFound();
}

class AnimalDetailError extends AnimalDetailState {
  final String message;

  const AnimalDetailError(this.message);
}

class AnimalDetailSuccess extends AnimalDetailState {
  final Animal animal;
  final List<Produccion> producciones;

  const AnimalDetailSuccess(this.animal, this.producciones);
}

class AnimalDetailController extends ChangeNotifier {
  AnimalDetailController({
    required this.animalId,
    required AnimalRepository animalRepository,
    required ProduccionRepository produccionRepository,
    required ActualizarAnimalUseCase actualizarAnimal,
    required DataChangeNotifier dataChanges,
  }) : _animalRepository = animalRepository,
       _produccionRepository = produccionRepository,
       _actualizarAnimal = actualizarAnimal {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final String animalId;
  final AnimalRepository _animalRepository;
  final ProduccionRepository _produccionRepository;
  final ActualizarAnimalUseCase _actualizarAnimal;

  final StreamController<UiEvent> _events =
      StreamController<UiEvent>.broadcast();
  Stream<UiEvent> get events => _events.stream;

  StreamSubscription<void>? _subscription;
  AnimalDetailState _state = const AnimalDetailLoading();
  bool _disposed = false;

  AnimalDetailState get state => _state;

  Future<void> retry() {
    _state = const AnimalDetailLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final animal = await _animalRepository.getById(animalId);
      if (animal == null) {
        if (_disposed) return;
        _state = const AnimalDetailNotFound();
        notifyListeners();
        return;
      }
      final producciones = await _produccionRepository.getByAnimal(animalId);
      if (_disposed) return;
      _state = AnimalDetailSuccess(animal, producciones);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = AnimalDetailError(errorMessage(e, 'Error al cargar el animal'));
      notifyListeners();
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

  Future<void> deleteAnimal(Animal animal) async {
    try {
      await _animalRepository.delete(animal.id);
      _events.add(const UiEvent.success('Eliminado de forma exitosa'));
    } catch (e) {
      _events.add(UiEvent.toast(errorMessage(e, 'Error al eliminar animal')));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _events.close();
    super.dispose();
  }
}
