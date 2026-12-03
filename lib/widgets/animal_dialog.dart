import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/photo_picker.dart';
import '../models/animal.dart';
import 'form_fields.dart';

class AnimalDialog extends StatefulWidget {
  final Animal? animal;
  final VoidCallback onClose;
  final ValueChanged<Animal> onSave;

  const AnimalDialog({
    super.key,
    this.animal,
    required this.onClose,
    required this.onSave,
  });

  @override
  State<AnimalDialog> createState() => _AnimalDialogState();
}

class _AnimalDialogState extends State<AnimalDialog> {
  late String? _foto;
  late String? _fotoError;
  late String _codigo;
  late String _nombre;
  late String _raza;
  late String _peso;
  late String _tipo;
  late String _sexo;
  late String _padre;
  late String _madre;
  late bool _activo;
  late String _estadoRepro;
  late String _fechaNacimiento;
  late String _partos;
  late String _motivo;

  bool get _esNuevo => widget.animal == null;

  @override
  void initState() {
    super.initState();
    final a = widget.animal;
    _foto = a?.fotoUri;
    _fotoError = a?.fotoError;
    _codigo = a?.codigo ?? '';
    _nombre = a?.nombre ?? '';
    _raza = a?.raza ?? '';
    _peso = a?.pesoActual.toString() ?? '0';
    _tipo = a?.tipo ?? 'Leche';
    _sexo = a?.sexo ?? 'Hembra';
    _padre = a?.padreNombre ?? '';
    _madre = a?.madreNombre ?? '';
    _activo = a?.activo ?? true;
    _estadoRepro = a?.estadoReproductivo ?? 'Ideal';
    _fechaNacimiento = a?.fechaNacimiento ?? '';
    _partos = a?.partos.toString() ?? '0';
    _motivo = a?.motivoEstado ?? '';
  }

  Future<void> _elegirFoto() async {
    try {
      final ruta = await PhotoPicker.pickAnimalPhoto();
      if (ruta != null && mounted) {
        setState(() {
          _foto = ruta;
          _fotoError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo seleccionar la foto')),
        );
      }
    }
  }

  void _guardar() {
    final peso = double.tryParse(_peso);
    if (peso == null || !peso.isFinite) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ingresa un peso válido.')));
      return;
    }
    final partos = int.tryParse(_partos);
    if (partos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un número de partos válido.')),
      );
      return;
    }
    final existente = widget.animal;

    widget.onSave(
      Animal(
        id: existente?.id ?? '',
        fincaId: existente?.fincaId ?? '',
        codigo: _codigo.trim(),
        nombre: _nombre.trim(),
        raza: _raza.trim(),
        pesoActual: peso,
        tipo: _tipo,
        sexo: _sexo,
        fechaNacimiento: _fechaNacimiento.trim(),
        madreNombre: _madre.trim(),
        madreRaza: existente?.madreRaza ?? '',
        padreNombre: _padre.trim(),
        padreRaza: existente?.padreRaza ?? '',
        fotoPath: existente?.fotoPath,
        fotoUri: _foto,
        activo: existente == null ? true : _activo,
        estadoReproductivo: _estadoRepro,
        partos: partos,
        motivoEstado: existente != null && !_activo ? _motivo : '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final ancho = size.width * 0.92;
    final alto = math.min(size.height * 0.9, 680.0);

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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _fotoWidget(),
                        const SizedBox(height: 4),
                        Text(
                          _foto == null ? 'Agregar foto' : 'Cambiar foto',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Codigo/Arete',
                          _codigo,
                          'Codigo/Arete',
                          onChanged: (v) => _codigo = v,
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Nombre',
                          _nombre,
                          'Nombre',
                          onChanged: (v) => _nombre = v,
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Raza',
                          _raza,
                          'Raza',
                          onChanged: (v) => _raza = v,
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Peso',
                          _peso,
                          'Peso (kg)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (v) => _peso = v,
                        ),
                        const SizedBox(height: 8),
                        DatePickerField(
                          'Fecha de nacimiento',
                          _fechaNacimiento,
                          onFechaChange: (v) => _fechaNacimiento = v,
                          lastDate: DateTime.now(),
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Partos',
                          _partos,
                          'N.º de partos',
                          keyboardType: TextInputType.number,
                          onChanged: (v) => _partos = v,
                        ),
                        const SizedBox(height: 10),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Etiqueta('Sexo'),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            PillBtn(
                              'Hembra',
                              _sexo == 'Hembra',
                              onClick: () => setState(() => _sexo = 'Hembra'),
                            ),
                            const SizedBox(width: 12),
                            PillBtn(
                              'Macho',
                              _sexo == 'Macho',
                              onClick: () => setState(() => _sexo = 'Macho'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Etiqueta('Tipo'),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            PillBtn(
                              'Carne',
                              _tipo == 'Carne',
                              onClick: () => setState(() => _tipo = 'Carne'),
                            ),
                            const SizedBox(width: 12),
                            PillBtn(
                              'Leche',
                              _tipo == 'Leche',
                              onClick: () => setState(() => _tipo = 'Leche'),
                            ),
                          ],
                        ),
                        if (!_esNuevo) ...[
                          const SizedBox(height: 10),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Etiqueta('Estado'),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              PillBtn(
                                'Activo',
                                _activo,
                                onClick: () => setState(() => _activo = true),
                              ),
                              const SizedBox(width: 12),
                              PillBtn(
                                'Inactivo',
                                !_activo,
                                onClick: () => setState(() => _activo = false),
                              ),
                            ],
                          ),
                          if (!_activo) ...[
                            const SizedBox(height: 10),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Etiqueta('Motivo del estado'),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                PillBtn(
                                  'En crecimiento',
                                  _motivo == 'En crecimiento',
                                  onClick: () => setState(
                                    () => _motivo = 'En crecimiento',
                                  ),
                                ),
                                PillBtn(
                                  'Pendiente',
                                  _motivo == 'Pendiente de venta',
                                  onClick: () => setState(
                                    () => _motivo = 'Pendiente de venta',
                                  ),
                                ),
                                PillBtn(
                                  'Vendido',
                                  _motivo == 'Vendido',
                                  onClick: () =>
                                      setState(() => _motivo = 'Vendido'),
                                ),
                              ],
                            ),
                          ],
                        ],
                        const SizedBox(height: 10),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Etiqueta('Estado reproductivo'),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            PillBtn(
                              'Ideal',
                              _estadoRepro == 'Ideal',
                              onClick: () =>
                                  setState(() => _estadoRepro = 'Ideal'),
                            ),
                            PillBtn(
                              'En gestión',
                              _estadoRepro == 'En gestión',
                              onClick: () =>
                                  setState(() => _estadoRepro = 'En gestión'),
                            ),
                            PillBtn(
                              'Descarte',
                              _estadoRepro == 'Descarte',
                              onClick: () =>
                                  setState(() => _estadoRepro = 'Descarte'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Genealogía',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        CampoForm(
                          'Padre',
                          _padre,
                          'Nombre del padre',
                          onChanged: (v) => _padre = v,
                        ),
                        const SizedBox(height: 8),
                        CampoForm(
                          'Madre',
                          _madre,
                          'Nombre de la madre',
                          onChanged: (v) => _madre = v,
                        ),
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
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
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
                          child: const Text('Guardar'),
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

  Widget _fotoWidget() {
    final ruta = _foto;
    final placeholder = const Center(
      child: Text('🖼', style: TextStyle(fontSize: 28)),
    );
    final contenido = ruta == null || ruta.isEmpty
        ? _fotoError == null
              ? placeholder
              : Tooltip(
                  message: _fotoError!,
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.deepOrange,
                  ),
                )
        : _esUrl(ruta)
        ? Image.network(
            ruta,
            width: 76,
            height: 76,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Tooltip(
              message: _fotoError ?? 'No se pudo cargar la fotografía.',
              child: placeholder,
            ),
          )
        : Image.file(
            File(ruta),
            width: 76,
            height: 76,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          );

    return GestureDetector(
      onTap: _elegirFoto,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFDCCFC7),
          border: Border.all(color: AppColors.brown),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: contenido,
      ),
    );
  }
}

bool _esUrl(String ruta) {
  final uri = Uri.tryParse(ruta);
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}
