import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/finanza.dart';
import 'form_fields.dart';

class FinanzaDialog extends StatefulWidget {
  final Finanza? finanza;
  final VoidCallback onClose;
  final ValueChanged<Finanza> onSave;

  const FinanzaDialog({
    super.key,
    this.finanza,
    required this.onClose,
    required this.onSave,
  });

  @override
  State<FinanzaDialog> createState() => _FinanzaDialogState();
}

class _FinanzaDialogState extends State<FinanzaDialog> {
  late bool _editando;
  late String _tipo;
  late String _categoria;
  late String _monto;
  late String _fecha;
  late String _descripcion;

  @override
  void initState() {
    super.initState();
    final f = widget.finanza;
    _editando = f == null;
    _tipo = f?.tipo ?? 'Ingreso';
    _categoria = f?.categoria ?? '';
    _monto = f?.monto.toString() ?? '';
    _fecha = f?.fecha ?? todayStr();
    _descripcion = f?.descripcion ?? '';
  }

  void _guardar() {
    if (!_editando) {
      setState(() => _editando = true);
      return;
    }

    final monto = double.tryParse(_monto);
    if (monto == null || !monto.isFinite) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ingresa un monto válido.')));
      return;
    }

    widget.onSave(
      Finanza(
        id: widget.finanza?.id ?? '',
        fincaId: widget.finanza?.fincaId ?? '',
        fecha: _fecha,
        tipo: _tipo,
        categoria: _categoria.trim(),
        monto: monto,
        descripcion: _descripcion.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final ancho = size.width * 0.92;
    final alto = math.min(size.height * 0.9, 640.0);
    final titulo = widget.finanza == null
        ? 'Nuevo Movimiento'
        : (_editando ? 'Editar Movimiento' : 'Detalle del Movimiento');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: SizedBox(
        width: ancho,
        height: alto,
        child: Material(
          color: AppColors.dialogBg,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 17, color: AppColors.brown),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _editando
                          ? [
                              const Etiqueta('Tipo'),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  PillBtn(
                                    'Ingreso',
                                    _tipo == 'Ingreso',
                                    onClick: () =>
                                        setState(() => _tipo = 'Ingreso'),
                                  ),
                                  const SizedBox(width: 12),
                                  PillBtn(
                                    'Gasto',
                                    _tipo == 'Gasto',
                                    onClick: () =>
                                        setState(() => _tipo = 'Gasto'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              CampoForm(
                                'Categoría',
                                _categoria,
                                'Categoría',
                                onChanged: (v) => _categoria = v,
                              ),
                              const SizedBox(height: 8),
                              CampoForm(
                                'Monto',
                                _monto,
                                '\$',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (v) => _monto = v,
                              ),
                              const SizedBox(height: 8),
                              DatePickerField(
                                'Fecha',
                                _fecha,
                                onFechaChange: (v) => _fecha = v,
                                lastDate: DateTime.now(),
                              ),
                              const SizedBox(height: 8),
                              DescripcionCampo(
                                _descripcion,
                                onChanged: (v) => _descripcion = v,
                              ),
                            ]
                          : [
                              DatoItem('Tipo', _tipo),
                              const SizedBox(height: 10),
                              DatoItem('Categoría', _categoria),
                              const SizedBox(height: 10),
                              DatoItem(
                                'Monto',
                                money(widget.finanza?.monto ?? 0.0),
                              ),
                              const SizedBox(height: 10),
                              DatoItem('Fecha', _fecha),
                              const SizedBox(height: 10),
                              DatoItem('Descripción', _descripcion),
                            ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: widget.onClose,
                        child: Text(
                          _editando ? 'Cancelar' : 'Cerrar',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: ElevatedButton(
                          onPressed: _guardar,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.orange,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(_editando ? 'Guardar' : 'Editar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
