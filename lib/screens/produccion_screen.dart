import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/produccion_controller.dart';
import '../controllers/ui_event.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/animal.dart';
import '../models/produccion.dart';
import '../widgets/common.dart';
import '../widgets/feedback.dart';
import '../widgets/produccion_dialog.dart';

class ProduccionScreen extends StatefulWidget {
  const ProduccionScreen({super.key});

  @override
  State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen> {
  late final ProduccionController _controller;
  StreamSubscription<UiEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ProduccionController>();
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
    Produccion? produccion,
    required List<Animal> animales,
  }) async {
    final guardada = await showDialog<Produccion>(
      context: context,
      builder: (dialogContext) => ProduccionDialog(
        produccion: produccion,
        animales: animales,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSave: (resultado) => Navigator.of(dialogContext).pop(resultado),
      ),
    );
    if (guardada == null || !mounted) return;

    if (produccion == null) {
      await _controller.addProduccion(guardada);
    } else {
      await _controller.updateProduccion(guardada);
    }
  }

  Future<void> _eliminar(Produccion produccion) async {
    _controller.pedirEliminar(produccion);
    final confirmar = await showAppConfirmDialog(
      context,
      titulo: 'Eliminar',
      mensaje:
          '¿Estás seguro de eliminar el registro de ${oneDecimal(produccion.litros)} L del ${produccion.fecha}?',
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
        if (state is ProduccionLoading) return const LoadingContent();
        if (state is ProduccionError) {
          return ErrorContent(state.message, onRetry: _controller.retry);
        }
        if (state is! ProduccionSuccess) return const SizedBox.shrink();

        final registros = state.producciones;
        final animales = state.animales;
        final hoy = todayStr();
        final litrosHoy = registros
            .where((p) => p.fecha == hoy)
            .fold<double>(0, (sum, p) => sum + p.litros);

        String nombreAnimal(String id) {
          final animal = animales.where((a) => a.id == id).toList();
          if (animal.isEmpty) return 'Animal no disponible';
          return animal.first.nombre.isEmpty
              ? animal.first.codigo
              : animal.first.nombre;
        }

        final ordenados = [...registros]
          ..sort((a, b) => b.fecha.compareTo(a.fecha));

        return Stack(
          children: [
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: _ProduccionHoyCard(litrosHoy),
                  ),
                  const SizedBox(height: 16),
                  if (registros.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Sin registros de producción',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        itemCount: ordenados.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final p = ordenados[index];
                          return _ProduccionCard(
                            produccion: p,
                            animal: nombreAnimal(p.animalId),
                            onClick: () => _abrirFormulario(
                              produccion: p,
                              animales: animales,
                            ),
                            onDelete: () => _eliminar(p),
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

class _ProduccionHoyCard extends StatelessWidget {
  final double litros;

  const _ProduccionHoyCard(this.litros);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Producción de Hoy',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            Text(
              '${oneDecimal(litros)} L',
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

class _ProduccionCard extends StatelessWidget {
  final Produccion produccion;
  final String animal;
  final VoidCallback onClick;
  final VoidCallback onDelete;

  const _ProduccionCard({
    required this.produccion,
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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text('🥛', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${oneDecimal(produccion.litros)} Litros',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Animal: $animal',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Text(
                          ' • ',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Turno: ${produccion.turno}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Fecha: ${produccion.fecha}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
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
