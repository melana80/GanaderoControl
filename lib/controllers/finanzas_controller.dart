import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_change_notifier.dart';
import '../data/repositories/finanza_repository.dart';
import '../domain/usecases.dart';
import '../models/finanza.dart';
import 'ui_event.dart';

sealed class FinanzasState {
  const FinanzasState();
}

class FinanzasLoading extends FinanzasState {
  const FinanzasLoading();
}

class FinanzasError extends FinanzasState {
  final String message;

  const FinanzasError(this.message);
}

class FinanzasSuccess extends FinanzasState {
  final List<Finanza> finanzas;
  final Finanza? porEliminar;

  const FinanzasSuccess(this.finanzas, [this.porEliminar]);
}

class FinanzasController extends ChangeNotifier {
  FinanzasController({
    required FinanzaRepository finanzaRepository,
    required RegistrarFinanzaUseCase registrarFinanza,
    required DataChangeNotifier dataChanges,
  }) : _finanzaRepository = finanzaRepository,
       _registrarFinanza = registrarFinanza {
    _subscription = dataChanges.changes.listen((_) => _load());
    _load();
  }

  final FinanzaRepository _finanzaRepository;
  final RegistrarFinanzaUseCase _registrarFinanza;

  final StreamController<UiEvent> _events =
      StreamController<UiEvent>.broadcast();
  Stream<UiEvent> get events => _events.stream;

  StreamSubscription<void>? _subscription;
  FinanzasState _state = const FinanzasLoading();
  List<Finanza> _finanzas = const [];
  Finanza? _porEliminar;
  bool _disposed = false;

  FinanzasState get state => _state;

  Future<void> retry() {
    _state = const FinanzasLoading();
    notifyListeners();
    return _load();
  }

  Future<void> _load() async {
    try {
      final finanzas = await _finanzaRepository.getAll();
      if (_disposed) return;
      _finanzas = finanzas;
      _state = FinanzasSuccess(finanzas, _porEliminar);
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _state = FinanzasError(errorMessage(e, 'Error al cargar las finanzas'));
      notifyListeners();
    }
  }

  Future<void> addFinanza(Finanza finanza) async {
    try {
      await _registrarFinanza(finanza);
      _events.add(const UiEvent.success('Movimiento registrado'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al guardar movimiento')),
      );
    }
  }

  Future<void> updateFinanza(Finanza finanza) async {
    try {
      await _finanzaRepository.update(finanza);
      _events.add(const UiEvent.success('Movimiento actualizado'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al actualizar movimiento')),
      );
    }
  }

  void pedirEliminar(Finanza finanza) {
    _porEliminar = finanza;
    _publish();
  }

  void cancelarEliminar() {
    _porEliminar = null;
    _publish();
  }

  Future<void> confirmarEliminar() async {
    final finanza = _porEliminar;
    if (finanza == null) return;
    try {
      await _finanzaRepository.delete(finanza.id);
      _porEliminar = null;
      _publish();
      _events.add(const UiEvent.success('Eliminado de forma exitosa'));
    } catch (e) {
      _events.add(
        UiEvent.toast(errorMessage(e, 'Error al eliminar movimiento')),
      );
    }
  }

  void _publish() {
    _state = FinanzasSuccess(_finanzas, _porEliminar);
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
