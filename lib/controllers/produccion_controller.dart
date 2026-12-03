import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/animal_repository.dart';
import '../data/repositories/produccion_repository.dart';
import '../domain/usecases.dart';
import '../models/animal.dart';
import '../models/produccion.dart';
import 'ui_event.dart';

sealed class ProduccionState {
  const ProduccionState();
}

class ProduccionLoading extends ProduccionState {
  const ProduccionLoading();
}

class ProduccionError extends ProduccionState {
  final String message;

  const ProduccionError(this.message);
}

class ProduccionSuccess extends ProduccionState {
  final List<Produccion> producciones;
  final List<Animal> animales;
  final Produccion? porEliminar;

  const ProduccionSuccess(this.producciones, this.animales, [this.porEliminar]);
}

class ProduccionController extends ChangeNotifier {
  ProduccionController({
    required ProduccionRepository produccionRepository,
    required AnimalRepository animalRepository,
    required RegistrarProduccionUseCase registrarProduccion,
    required DataChangeNotifier dataChanges,
  }) : _produccionRepository = produccionRepository,
       _animalRepository = animalRepository,
       _registrarProduccion = registrarProduccion {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final ProduccionRepository _produccionRepository;
  final AnimalRepository _animalRepository;
  final RegistrarProduccionUseCase _registrarProduccion;

  final StreamController<UiEvent> _events =
      StreamController<UiEvent>.broadcast();
  Stream<UiEvent> get events => _events.stream;

  StreamSubscription<void>? _subscription;
  ProduccionState _state = const ProduccionLoading();
  List<Produccion> _producciones = const [];
  List<Animal> _animales = const [];
  Produccion? _porEliminar;
  bool _disposed = false;

  ProduccionState get state => _state;

  Future<void> retry() {
    _state = const ProduccionLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final produccionesFuture = _produccionRepository.getAll();
      final animalesFuture = _animalRepository.getAll();
      final producciones = await produccionesFuture;
      final animales = await animalesFuture;
      if (_disposed) return;
      _producciones = producciones;
      _animales = animales;
      _state = ProduccionSuccess(producciones, animales, _porEliminar);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = ProduccionError(
        errorMessage(e, 'Error al cargar los registros de producción'),
      );
      notifyListeners();
    }
  }

  Future<void> addProduccion(Produccion produccion) async {
    try {
      await _registrarProduccion(produccion);
      _events.add(const UiEvent.success('Producción registrada'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al guardar producción')),
      );
    }
  }

  Future<void> updateProduccion(Produccion produccion) async {
    try {
      await _produccionRepository.update(produccion);
      _events.add(const UiEvent.success('Producción actualizada'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al actualizar producción')),
      );
    }
  }

  void pedirEliminar(Produccion produccion) {
    _porEliminar = produccion;
    _publish();
  }

  void cancelarEliminar() {
    _porEliminar = null;
    _publish();
  }

  Future<void> confirmarEliminar() async {
    final produccion = _porEliminar;
    if (produccion == null) return;
    try {
      await _produccionRepository.delete(produccion.id);
      _porEliminar = null;
      _publish();
      _events.add(const UiEvent.success('Eliminado de forma exitosa'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al eliminar producción')),
      );
    }
  }

  void _publish() {
    _state = ProduccionSuccess(_producciones, _animales, _porEliminar);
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
