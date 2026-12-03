import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../controllers/animal_detail_controller.dart';
import '../controllers/ui_event.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/fechas.dart';
import '../models/animal.dart';
import '../models/produccion.dart';
import '../widgets/animal_dialog.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/feedback.dart';

class AnimalDetailScreen extends StatefulWidget {
  const AnimalDetailScreen({super.key});

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  late final AnimalDetailController _controller;
  StreamSubscription<UiEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _controller = context.read<AnimalDetailController>();
    _subscription = _controller.events.listen(_handleEvent);
  }

  Future<void> _handleEvent(UiEvent event) async {
    if (!mounted) return;
    if (event.kind == UiEventKind.toast) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(event.message)));
      return;
    }

    final fueEliminacion = event.message == 'Eliminado de forma exitosa';
    await showAppSuccessDialog(context, event.message);
    if (fueEliminacion && mounted && context.canPop()) {
      context.pop();
    }
  }

  Future<void> _abrirEdicion(Animal animal) async {
    final actualizado = await showDialog<Animal>(
      context: context,
      builder: (dialogContext) => AnimalDialog(
        animal: animal,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSave: (resultado) => Navigator.of(dialogContext).pop(resultado),
      ),
    );
    if (actualizado == null || !mounted) return;
    await _controller.updateAnimal(actualizado);
  }

  Future<void> _eliminar(Animal animal) async {
    final nombre = animal.nombre.isNotEmpty ? ' (${animal.nombre})' : '';
    final confirmar = await showAppConfirmDialog(
      context,
      titulo: 'Eliminar animal',
      mensaje:
          '¿Estás seguro de eliminar el animal ${animal.codigo}$nombre? Se eliminarán también sus registros asociados.',
    );
    if (!mounted || !confirmar) return;
    await _controller.deleteAnimal(animal);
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
        if (state is AnimalDetailLoading) return const LoadingContent();
        if (state is AnimalDetailError) {
          return ErrorContent(state.message, onRetry: _controller.retry);
        }
        if (state is AnimalDetailNotFound) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Animal no encontrado',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    if (context.canPop()) context.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Volver'),
                ),
              ],
            ),
          );
        }
        if (state is! AnimalDetailSuccess) {
          return const SizedBox.shrink();
        }

        return _Contenido(
          animal: state.animal,
          producciones: state.producciones,
          onEdit: () => _abrirEdicion(state.animal),
          onDelete: () => _eliminar(state.animal),
          onBack: () {
            if (context.canPop()) context.pop();
          },
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  final Animal animal;
  final List<Produccion> producciones;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onBack;

  const _Contenido({
    required this.animal,
    required this.producciones,
    required this.onEdit,
    required this.onDelete,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final recientes = producciones.take(7).toList().reversed.toList();
    final totalLitros = producciones.fold<double>(
      0,
      (sum, p) => sum + p.litros,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(
                  Icons.arrow_back,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'Detalle del animal',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            elevation: 3,
            color: AppColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 78,
                      height: 78,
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
                      children: [
                        Text(
                          '${animal.codigo.isEmpty ? 'Sin código' : animal.codigo}${animal.nombre.isNotEmpty ? '-${animal.nombre}' : ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        EstadoBadge(
                          activo: animal.activo,
                          motivo: animal.motivoEstado,
                        ),
                        const SizedBox(height: 6),
                        EstadoReproBadge(animal.estadoReproductivo),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _DetalleSeccion(
            titulo: 'Información',
            children: [
              DatoFila('Raza', animal.raza.isEmpty ? '—' : animal.raza),
              DatoFila('Tipo', animal.tipo),
              DatoFila('Sexo', animal.sexo),
              DatoFila('Peso actual', '${animal.pesoActual} kg'),
              DatoFila(
                'Fecha de nacimiento',
                animal.fechaNacimiento.isEmpty ? '—' : animal.fechaNacimiento,
              ),
              DatoFila('Edad', Fechas.calcularEdad(animal.fechaNacimiento)),
              DatoFila('Estado', animal.activo ? 'Activo' : 'Inactivo'),
              if (!animal.activo && animal.motivoEstado.isNotEmpty)
                DatoFila('Motivo del estado', animal.motivoEstado),
            ],
          ),
          const SizedBox(height: 12),
          _DetalleSeccion(
            titulo: 'Genealogía',
            children: [
              DatoFila(
                'Padre',
                animal.padreNombre.isEmpty ? '—' : animal.padreNombre,
              ),
              DatoFila(
                'Raza del padre',
                animal.padreRaza.isEmpty ? '—' : animal.padreRaza,
              ),
              DatoFila(
                'Madre',
                animal.madreNombre.isEmpty ? '—' : animal.madreNombre,
              ),
              DatoFila(
                'Raza de la madre',
                animal.madreRaza.isEmpty ? '—' : animal.madreRaza,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetalleSeccion(
            titulo: 'Reproducción',
            children: [
              DatoFila(
                'Partos',
                animal.partos > 0 ? animal.partos.toString() : 'No aplica',
              ),
              DatoFila(
                'Partos por año',
                Fechas.partosPorAnio(animal.partos, animal.fechaNacimiento),
              ),
            ],
          ),
          if (animal.tipo == 'Leche') ...[
            const SizedBox(height: 12),
            _DetalleSeccion(
              titulo: 'Producción de leche',
              children: [
                ResumenProduccion(
                  totalRegistros: producciones.length,
                  totalLitros: totalLitros,
                ),
                const SizedBox(height: 4),
                if (producciones.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Sin registros de producción para este animal.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  GraficaBarras(
                    datos: recientes.map((p) {
                      final fecha = p.fecha.length >= 5
                          ? p.fecha.substring(p.fecha.length - 5)
                          : p.fecha;
                      return BarDatum(fecha, p.litros);
                    }).toList(),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                  label: const Text('Editar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brown,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete, color: Colors.white, size: 18),
                  label: const Text('Eliminar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DetalleSeccion extends StatelessWidget {
  final String titulo;
  final List<Widget> children;

  const _DetalleSeccion({required this.titulo, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
