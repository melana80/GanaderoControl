import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../controllers/dashboard_controller.dart';
import '../controllers/ui_event.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../core/utils/pdf_report.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _exportar(BuildContext context, DashboardSuccess state) async {
    try {
      final bytes = await ReportePdf.generar(
        state.animales,
        state.producciones,
        state.finanzas,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'reporte_ganadero_${todayStr()}.pdf',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Reporte exportado')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMessage(error, 'No se pudo generar o compartir el PDF.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardController>(
      builder: (context, controller, _) {
        final state = controller.state;
        if (state is DashboardLoading) return const LoadingContent();
        if (state is DashboardError) {
          return ErrorContent(state.message, onRetry: controller.retry);
        }
        if (state is! DashboardSuccess) return const SizedBox.shrink();
        if (state.animales.isEmpty &&
            state.producciones.isEmpty &&
            state.vacunas.isEmpty &&
            state.finanzas.isEmpty) {
          return const EmptyContent(
            'Todavía no hay datos de negocio. Registra un animal para comenzar.',
          );
        }

        final hoy = todayStr();
        final mes = hoy.substring(0, 7);
        final activos = state.animales.where((a) => a.activo).length;
        final litrosHoy = state.producciones
            .where((p) => p.fecha == hoy)
            .fold<double>(0, (sum, p) => sum + p.litros);
        final vacunasPend = state.vacunas
            .where((v) => v.proximaFecha.isNotEmpty)
            .length;
        final balance = state.finanzas
            .where((f) => f.fecha.startsWith(mes))
            .fold<double>(
              0,
              (sum, f) => sum + (f.tipo == 'Ingreso' ? f.monto : -f.monto),
            );

        final days = last7Days();
        final datos = days.map((d) {
          final litros = state.producciones
              .where((p) => p.fecha == d.date)
              .fold<double>(0, (sum, p) => sum + p.litros);
          return BarDatum(d.label, litros);
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'Animales activos',
                      value: activos.toString(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'Leche hoy',
                      value: '${oneDecimal(litrosHoy)} L',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'Vacunas',
                      value: vacunasPend.toString(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      label: 'Balance mes',
                      value: money(balance),
                      accent: balance >= 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: () => _exportar(context, state),
                  icon: const Icon(
                    Icons.picture_as_pdf,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text('Exportar reporte PDF'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Producción últimos 7 días',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GraficaBarras(datos: datos, showValues: false),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _DashboardCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen del hato',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ResumenRow(
                      'Total de animales',
                      state.animales.length.toString(),
                    ),
                    _ResumenRow(
                      'Hembras',
                      state.animales
                          .where((a) => a.sexo == 'Hembra')
                          .length
                          .toString(),
                    ),
                    _ResumenRow(
                      'Machos',
                      state.animales
                          .where((a) => a.sexo == 'Macho')
                          .length
                          .toString(),
                    ),
                    _ResumenRow(
                      'Producción acumulada',
                      '${oneDecimal(state.producciones.fold<double>(0, (sum, p) => sum + p.litros))} L',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final Widget child;

  const _DashboardCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _ResumenRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResumenRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
