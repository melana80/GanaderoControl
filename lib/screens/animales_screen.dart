import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../controllers/animales_controller.dart';
import '../controllers/ui_event.dart';
import '../core/theme/app_colors.dart';
import '../models/animal.dart';
import '../widgets/animal_dialog.dart';
import '../widgets/common.dart';
import '../widgets/feedback.dart';

class AnimalesScreen extends StatefulWidget {
  const AnimalesScreen({super.key});

  @override
  State<AnimalesScreen> createState() => _AnimalesScreenState();
}

class _AnimalesScreenState extends State<AnimalesScreen> {
  late final AnimalesController _controller;
  StreamSubscription<UiEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _controller = context.read<AnimalesController>();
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

  Future<void> _abrirFormulario({Animal? animal}) async {
    final guardado = await showDialog<Animal>(
      context: context,
      builder: (dialogContext) => AnimalDialog(
        animal: animal,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSave: (resultado) => Navigator.of(dialogContext).pop(resultado),
      ),
    );
    if (guardado == null || !mounted) return;

    if (animal == null) {
      await _controller.addAnimal(guardado);
    } else {
      await _controller.updateAnimal(guardado);
    }
  }

  Future<void> _pedirEliminar(Animal animal) async {
    _controller.pedirEliminar(animal);
    final nombre = animal.nombre.isNotEmpty ? ' (${animal.nombre})' : '';
    final confirmar = await showAppConfirmDialog(
      context,
      titulo: 'Eliminar animal',
      mensaje:
          '¿Estás seguro de eliminar el animal ${animal.codigo}$nombre? Se eliminarán también sus registros asociados.',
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
        if (state is AnimalesLoading) return const LoadingContent();
        if (state is AnimalesError) {
          return ErrorContent(state.message, onRetry: _controller.retry);
        }
        if (state is! AnimalesSuccess) return const SizedBox.shrink();

        final animales = state.animales;
        final activos = animales.where((a) => a.activo).toList();
        final inactivos = animales.where((a) => !a.activo).toList();

        return Stack(
          children: [
            if (animales.isEmpty)
              const Center(
                child: Text(
                  'No hay animales registrados',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  for (final animal in activos) ...[
                    _AnimalCard(
                      animal: animal,
                      onClick: () =>
                          context.push('/animal_detail/${animal.id}'),
                      onEdit: () => _abrirFormulario(animal: animal),
                      onDelete: () => _pedirEliminar(animal),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (inactivos.isNotEmpty) ...[
                    SeccionTitulo('Animales inactivos (${inactivos.length})'),
                    for (final animal in inactivos) ...[
                      const SizedBox(height: 12),
                      _AnimalCard(
                        animal: animal,
                        onClick: () =>
                            context.push('/animal_detail/${animal.id}'),
                        onEdit: () => _abrirFormulario(animal: animal),
                        onDelete: () => _pedirEliminar(animal),
                      ),
                    ],
                  ],
                ],
              ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton(
                onPressed: () => _abrirFormulario(),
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

class _AnimalCard extends StatelessWidget {
  final Animal animal;
  final VoidCallback onClick;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AnimalCard({
    required this.animal,
    required this.onClick,
    required this.onEdit,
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
          padding: const EdgeInsets.all(10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: FotoAnimal(
                      uri: animal.fotoUri,
                      sexo: animal.sexo,
                      errorMessage: animal.fotoError,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${animal.codigo}${animal.nombre.isNotEmpty ? '-${animal.nombre}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${animal.raza.isEmpty ? 'Raza' : animal.raza} - ${animal.tipo} - ${animal.pesoActual} kg',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Madre: ${animal.madreNombre.isEmpty ? '—' : animal.madreNombre}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Padre: ${animal.padreNombre.isEmpty ? '—' : animal.padreNombre}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    EstadoBadge(
                      activo: animal.activo,
                      motivo: animal.motivoEstado,
                    ),
                    _CircleAction(icon: Icons.edit, onTap: onEdit, size: 21),
                    _CircleAction(
                      icon: Icons.delete,
                      onTap: onDelete,
                      size: 23,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _CircleAction({
    required this.icon,
    required this.onTap,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 35,
        height: 35,
        decoration: BoxDecoration(
          color: AppColors.orange.withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.orange, size: size),
      ),
    );
  }
}
