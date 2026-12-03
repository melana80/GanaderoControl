import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/animal.dart';
import '../models/vacuna.dart';
import 'form_fields.dart';
import 'selector_animal.dart';

class VacunaDialog extends StatefulWidget {
  final Vacuna? vacuna;
  final List<Animal> animales;
  final VoidCallback onClose;
  final ValueChanged<Vacuna> onSave;

  const VacunaDialog({
    super.key,
    this.vacuna,
    required this.animales,
    required this.onClose,
    required this.onSave,
  });

  @override
  State<VacunaDialog> createState() => _VacunaDialogState();
}

class _VacunaDialogState extends State<VacunaDialog> {
  late bool _editando;
  late String _tipo;
  late String _fecha;
  late String _proxima;
  late String _animalId;

  @override
  void initState() {
    super.initState();
    final v = widget.vacuna;
    _editando = v == null;
    _tipo = v?.tipo ?? '';
    _fecha = v?.fechaAplicacion ?? todayStr();
    _proxima = v?.proximaFecha ?? '';
    _animalId = v?.animalId ?? '';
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
    if (_tipo.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El tipo de vacuna es obligatorio.')),
      );
      return;
    }

    widget.onSave(
      Vacuna(
        id: widget.vacuna?.id ?? '',
        fincaId: widget.vacuna?.fincaId ?? '',
        animalId: _animalId,
        tipo: _tipo.trim(),
        fechaAplicacion: _fecha,
        proximaFecha: _proxima,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final ancho = size.width * 0.92;
    final alto = math.min(size.height * 0.9, 620.0);
    final titulo = widget.vacuna == null
        ? 'Registrar Vacuna'
        : (_editando ? 'Editar Vacuna' : 'Detalle de Vacuna');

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
                                'Tipo de vacuna',
                                _tipo,
                                'Tipo de vacuna',
                                onChanged: (v) => _tipo = v,
                              ),
                              const SizedBox(height: 8),
                              DatePickerField(
                                'Fecha',
                                _fecha,
                                onFechaChange: (v) => _fecha = v,
                                lastDate: DateTime.now(),
                              ),
                              const SizedBox(height: 8),
                              DatePickerField(
                                'Próxima dosis',
                                _proxima,
                                onFechaChange: (v) => _proxima = v,
                                firstDate: DateTime.tryParse(_fecha),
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
                              DatoItem('Tipo de vacuna', _tipo),
                              const SizedBox(height: 10),
                              DatoItem('Fecha de aplicación', _fecha),
                              const SizedBox(height: 10),
                              DatoItem('Próxima dosis', _proxima),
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
