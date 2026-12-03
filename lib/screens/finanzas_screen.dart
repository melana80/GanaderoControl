import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/finanzas_controller.dart';
import '../controllers/ui_event.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/finanza.dart';
import '../widgets/common.dart';
import '../widgets/feedback.dart';
import '../widgets/finanza_dialog.dart';

class FinanzasScreen extends StatefulWidget {
  const FinanzasScreen({super.key});

  @override
  State<FinanzasScreen> createState() => _FinanzasScreenState();
}

class _FinanzasScreenState extends State<FinanzasScreen> {
  late final FinanzasController _controller;
  StreamSubscription<UiEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _controller = context.read<FinanzasController>();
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

  Future<void> _abrirFormulario({Finanza? finanza}) async {
    final guardada = await showDialog<Finanza>(
      context: context,
      builder: (dialogContext) => FinanzaDialog(
        finanza: finanza,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSave: (resultado) => Navigator.of(dialogContext).pop(resultado),
      ),
    );
    if (guardada == null || !mounted) return;

    if (finanza == null) {
      await _controller.addFinanza(guardada);
    } else {
      await _controller.updateFinanza(guardada);
    }
  }

  Future<void> _eliminar(Finanza finanza) async {
    _controller.pedirEliminar(finanza);
    final categoria = finanza.categoria.isEmpty
        ? finanza.tipo
        : finanza.categoria;
    final confirmar = await showAppConfirmDialog(
      context,
      titulo: 'Eliminar',
      mensaje:
          '¿Estás seguro de eliminar el movimiento "$categoria" por ${money(finanza.monto)}?',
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
        if (state is FinanzasLoading) return const LoadingContent();
        if (state is FinanzasError) {
          return ErrorContent(state.message, onRetry: _controller.retry);
        }
        if (state is! FinanzasSuccess) return const SizedBox.shrink();

        final movimientos = state.finanzas;
        final ingresos = movimientos
            .where((f) => f.tipo == 'Ingreso')
            .fold<double>(0, (sum, f) => sum + f.monto);
        final gastos = movimientos
            .where((f) => f.tipo == 'Gasto')
            .fold<double>(0, (sum, f) => sum + f.monto);
        final balance = ingresos - gastos;
        final ordenados = [...movimientos]
          ..sort((a, b) => b.fecha.compareTo(a.fecha));

        return Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _ResumenCard(
                                titulo: 'Ingresos',
                                valor: money(ingresos),
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _ResumenCard(
                                titulo: 'Gastos',
                                valor: money(gastos),
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            SizedBox(
                              width: MediaQuery.sizeOf(context).width * 0.48,
                              child: _ResumenCard(
                                titulo: 'Balance',
                                valor: money(balance),
                                color: balance >= 0
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (movimientos.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Sin movimientos registrados',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: ordenados.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final f = ordenados[index];
                          return _FinanzaCard(
                            finanza: f,
                            onClick: () => _abrirFormulario(finanza: f),
                            onDelete: () => _eliminar(f),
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

class _ResumenCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final Color color;

  const _ResumenCard({
    required this.titulo,
    required this.valor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              valor,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinanzaCard extends StatelessWidget {
  final Finanza finanza;
  final VoidCallback onClick;
  final VoidCallback onDelete;

  const _FinanzaCard({
    required this.finanza,
    required this.onClick,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final esIngreso = finanza.tipo == 'Ingreso';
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
              Text(
                esIngreso ? '📈' : '📉',
                style: const TextStyle(fontSize: 34),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            finanza.categoria.isEmpty
                                ? 'Sin categoría'
                                : finanza.categoria,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${esIngreso ? '+' : '-'}${money(finanza.monto)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: esIngreso
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            finanza.categoria,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Text(
                          ' • ',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          finanza.fecha,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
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
