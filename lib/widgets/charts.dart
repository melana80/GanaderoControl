import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';

class BarDatum {
  final String label;
  final double value;

  const BarDatum(this.label, this.value);
}

class GraficaBarras extends StatelessWidget {
  final List<BarDatum> datos;
  final bool showValues;

  const GraficaBarras({super.key, required this.datos, this.showValues = true});

  @override
  Widget build(BuildContext context) {
    if (datos.isEmpty) {
      return const Text(
        'Sin registros de producción',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      );
    }

    final maxValue = datos.fold<double>(0, (max, d) {
      return d.value > max ? d.value : max;
    });
    final maximo = maxValue < 1 ? 1.0 : maxValue;

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final disponible = (constraints.maxWidth - spacing * (datos.length + 1))
            .clamp(40.0, double.infinity)
            .toDouble();
        final anchoBarra = (disponible / datos.length)
            .clamp(4.0, 28.0)
            .toDouble();
        const altoGrafica = 108.0;

        return SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(width: spacing),
              for (final dato in datos) ...[
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (showValues)
                        Text(
                          dato.value % 1 == 0
                              ? dato.value.toInt().toString()
                              : oneDecimal(dato.value),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3D2C29),
                          ),
                        ),
                      const SizedBox(height: 2),
                      Container(
                        width: anchoBarra,
                        height: (dato.value / maximo * altoGrafica)
                            .clamp(4.0, altoGrafica)
                            .toDouble(),
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dato.label,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: spacing),
              ],
            ],
          ),
        );
      },
    );
  }
}

class ResumenProduccion extends StatelessWidget {
  final int totalRegistros;
  final double totalLitros;

  const ResumenProduccion({
    super.key,
    required this.totalRegistros,
    required this.totalLitros,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Registros: $totalRegistros',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Text(
          'Total: ${oneDecimal(totalLitros)} L',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
