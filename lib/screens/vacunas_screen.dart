import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/ui_event.dart';
import '../controllers/vacunas_controller.dart';
import '../core/theme/app_colors.dart';
import '../models/animal.dart';
import '../models/vacuna.dart';
import '../widgets/common.dart';
import '../widgets/feedback.dart';
import '../widgets/vacuna_dialog.dart';

class VacunasScreen extends StatefulWidget {
  const VacunasScreen({super.key});

  @override
  State<VacunasScreen> createState() => _VacunasScreenState();
}

class _VacunasScreenState extends State<VacunasScreen> {
  late final VacunasController _controller;
  StreamSubscription<UiEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _controller = context.read<VacunasController>();
    _subscription = _controller.events.listen(_handleEvent);
  }

  Future<void> _handleEvent(UiEvent event) async {
    if (!mounted) return;
    if (event.kind == UiEventKind.toast) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(event.message)));
      return;
    }
    await showAppSuccessDialog(context, event.message);
  }

  Future<void> _abrirFormulario({
    Vacuna? vacuna,
    required List<Animal> animales,
  }) async {
    final guardada = await showDialog<Vacuna>(
      context: context,
      builder: (dialogContext) => VacunaDialog(
        vacuna: vacuna,
        animales: animales,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSave: (resultado) => Navigator.of(dialogContext).pop(resultado),
      ),
    );
    if (guardada == null || !mounted) return;

    if (vacuna == null) {
      await _controller.addVacuna(guardada);
    } else {
      await _controller.updateVacuna(guardada);
    }
  }

  Future<void> _eliminar(Vacuna vacuna) async {
    _controller.pedirEliminar(vacuna);
    final confirmar = await showAppConfirmDialog(
      context,
      titulo: 'Eliminar',
      mensaje: '¿Estás seguro de eliminar la vacuna "${vacuna.tipo}"?',
    );
    if (!mounted) return;

    if (confirmar) {
      await _controller.confirmarEliminar();
    } else {
      _controller.cancelarEliminar();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final state = _controller.state;
        if (state is VacunasLoading) return const LoadingContent();
        if (state is VacunasError) {
          return ErrorContent(state.message, onRetry: _controller.retry);
        }
        if (state is! VacunasSuccess) return const SizedBox.shrink();

        final vacunas = state.vacunas;
        final animales = state.animales;

        String nombreAnimal(String id) {
          final animal = animales.where((a) => a.id == id).toList();
          if (animal.isEmpty) return 'Animal no disponible';
          return animal.first.nombre.isEmpty
              ? animal.first.codigo
              : animal.first.nombre;
        }

        return Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: _VacunasCountCard(vacunas.length),
                  ),
                  const SizedBox(height: 16),
                  if (vacunas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Sin vacunas registradas',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        itemCount: vacunas.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final v = vacunas[index];
                          return _VacunaCard(
                            vacuna: v,
                            animal: nombreAnimal(v.animalId),
                            onClick: () =>
                                _abrirFormulario(vacuna: v, animales: animales),
                            onDelete: () => _eliminar(v),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton(
                onPressed: () => _abrirFormulario(animales: animales),
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VacunasCountCard extends StatelessWidget {
  final int total;

  const _VacunasCountCard(this.total);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          children: [
            const Text(
              'Vacunas Registradas',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            Text(
              total.toString(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w500,
                color: AppColors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VacunaCard extends StatelessWidget {
  final Vacuna vacuna;
  final String animal;
  final VoidCallback onClick;
  final VoidCallback onDelete;

  const _VacunaCard({
    required this.vacuna,
    required this.animal,
    required this.onClick,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onClick,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Text('💉', style: TextStyle(fontSize: 34)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vacuna.tipo,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      animal,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Row(
                      children: [
                        const Text(
                          'Aplicada:',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          vacuna.fechaAplicacion,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text(
                          'Próxima:',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          vacuna.proximaFecha.isEmpty
                              ? '—'
                              : vacuna.proximaFecha,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDelete,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete,
                    color: AppColors.orange,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
