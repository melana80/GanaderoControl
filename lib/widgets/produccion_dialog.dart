import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/animal.dart';
import '../models/produccion.dart';
import 'form_fields.dart';
import 'selector_animal.dart';

class ProduccionDialog extends StatefulWidget {
  final Produccion? produccion;
  final List<Animal> animales;
  final VoidCallback onClose;
  final ValueChanged<Produccion> onSave;

  const ProduccionDialog({
    super.key,
    this.produccion,
    required this.animales,
    required this.onClose,
    required this.onSave,
  });

  @override
  State<ProduccionDialog> createState() => _ProduccionDialogState();
}

class _ProduccionDialogState extends State<ProduccionDialog> {
  late bool _editando;
  late String _litros;
  late String _fecha;
  late String _turno;
  late String _animalId;

  @override
  void initState() {
    super.initState();
    final p = widget.produccion;
    _editando = p == null;
    _litros = p?.litros.toString() ?? '';
    _fecha = p?.fecha ?? todayStr();
    _turno = p?.turno ?? 'Mañana';
    _animalId = p?.animalId ?? '';
  }

  String get _nombreAnimal {
    final animal = widget.animales.where((a) => a.id == _animalId).toList();
    if (animal.isEmpty) return 'Seleccionar animal';
    return animal.first.nombre.isEmpty
        ? animal.first.codigo
        : animal.first.nombre;
  }

  void _guardar() {
    if (!_editando) {
      setState(() => _editando = true);
      return;
    }

    final litros = double.tryParse(_litros);
    if (litros == null || !litros.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa una cantidad de litros válida.')),
      );
      return;
    }

    widget.onSave(
      Produccion(
        id: widget.produccion?.id ?? '',
        fincaId: widget.produccion?.fincaId ?? '',
        animalId: _animalId,
        fecha: _fecha.trim(),
        turno: _turno,
        litros: litros,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final ancho = size.width * 0.92;
    final alto = math.min(size.height * 0.9, 620.0);
    final titulo = widget.produccion == null
        ? 'Registrar Producción'
        : (_editando ? 'Editar Producción' : 'Detalle de Producción');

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
                              CampoForm(
                                'Litros',
                                _litros,
                                'Litros',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (v) => _litros = v,
                              ),
                              const SizedBox(height: 8),
                              DatePickerField(
                                'Fecha',
                                _fecha,
                                onFechaChange: (v) => _fecha = v,
                                lastDate: DateTime.now(),
                              ),
                              const SizedBox(height: 10),
                              const Etiqueta('Turno'),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  PillBtn(
                                    'Mañana',
                                    _turno == 'Mañana',
                                    onClick: () =>
                                        setState(() => _turno = 'Mañana'),
                                  ),
                                  const SizedBox(width: 12),
                                  PillBtn(
                                    'Tarde',
                                    _turno == 'Tarde',
                                    onClick: () =>
                                        setState(() => _turno = 'Tarde'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Etiqueta('Animal'),
                              const SizedBox(height: 6),
                              SelectorAnimal(
                                seleccionado: _nombreAnimal,
                                animales: widget.animales,
                                onSelect: (id) =>
                                    setState(() => _animalId = id),
                              ),
                            ]
                          : [
                              DatoItem('Litros', '$_litros L'),
                              const SizedBox(height: 10),
                              DatoItem('Fecha', _fecha),
                              const SizedBox(height: 10),
                              DatoItem('Turno', _turno),
                              const SizedBox(height: 10),
                              DatoItem('Animal', _nombreAnimal),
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
