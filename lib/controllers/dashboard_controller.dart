import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/animal_repository.dart';
import '../data/repositories/finanza_repository.dart';
import '../data/repositories/produccion_repository.dart';
import '../data/repositories/vacuna_repository.dart';
import '../models/animal.dart';
import '../models/finanza.dart';
import '../models/produccion.dart';
import '../models/vacuna.dart';
import 'ui_event.dart';

sealed class DashboardState {
  const DashboardState();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError(this.message);
}

class DashboardSuccess extends DashboardState {
  final List<Animal> animales;
  final List<Produccion> producciones;
  final List<Vacuna> vacunas;
  final List<Finanza> finanzas;

  const DashboardSuccess(
    this.animales,
    this.producciones,
    this.vacunas,
    this.finanzas,
  );
}

class DashboardController extends ChangeNotifier {
  DashboardController({
    required AnimalRepository animalRepository,
    required ProduccionRepository produccionRepository,
    required VacunaRepository vacunaRepository,
    required FinanzaRepository finanzaRepository,
    required DataChangeNotifier dataChanges,
  }) : _animalRepository = animalRepository,
       _produccionRepository = produccionRepository,
       _vacunaRepository = vacunaRepository,
       _finanzaRepository = finanzaRepository {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final AnimalRepository _animalRepository;
  final ProduccionRepository _produccionRepository;
  final VacunaRepository _vacunaRepository;
  final FinanzaRepository _finanzaRepository;

  StreamSubscription<void>? _subscription;
  DashboardState _state = const DashboardLoading();
  bool _disposed = false;

  DashboardState get state => _state;

  Future<void> retry() {
    _state = const DashboardLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final animalesFuture = _animalRepository.getAll();
      final produccionesFuture = _produccionRepository.getAll();
      final vacunasFuture = _vacunaRepository.getAll();
      final finanzasFuture = _finanzaRepository.getAll();

      final animales = await animalesFuture;
      final producciones = await produccionesFuture;
      final vacunas = await vacunasFuture;
      final finanzas = await finanzasFuture;

      if (_disposed) return;
      _state = DashboardSuccess(animales, producciones, vacunas, finanzas);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = DashboardError(errorMessage(e, 'Error al cargar los datos'));
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
