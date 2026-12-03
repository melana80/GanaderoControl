import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';

class Etiqueta extends StatelessWidget {
  final String texto;

  const Etiqueta(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class CampoForm extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final String placeholder;
  final TextInputType keyboardType;
  final ValueChanged<String> onChanged;

  const CampoForm(
    this.etiqueta,
    this.valor,
    this.placeholder, {
    super.key,
    this.keyboardType = TextInputType.text,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 2),
          child: Text(
            etiqueta,
            style: const TextStyle(fontSize: 13, color: AppColors.brown),
          ),
        ),
        TextFormField(
          initialValue: valor,
          onChanged: onChanged,
          keyboardType: keyboardType,
          cursorColor: AppColors.brown,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.brown),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.brown),
            ),
          ),
        ),
      ],
    );
  }
}

class PillBtn extends StatelessWidget {
  final String texto;
  final bool seleccionado;
  final VoidCallback onClick;
  final double width;

  const PillBtn(
    this.texto,
    this.seleccionado, {
    super.key,
    required this.onClick,
    this.width = 110,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      child: Container(
        width: width,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.brown : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.brown),
        ),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: seleccionado ? Colors.white : AppColors.brown,
          ),
        ),
      ),
    );
  }
}

class DatoItem extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const DatoItem(this.etiqueta, this.valor, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Text(
          valor.isEmpty ? '—' : valor,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class DatePickerField extends StatelessWidget {
  final String etiqueta;
  final String fecha;
  final ValueChanged<String> onFechaChange;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const DatePickerField(
    this.etiqueta,
    this.fecha, {
    super.key,
    required this.onFechaChange,
    this.firstDate,
    this.lastDate,
  });

  Future<void> _elegir(BuildContext context) async {
    final first = firstDate ?? DateTime(1950);
    final last = lastDate ?? DateTime(2100);
    var inicial = DateTime.tryParse(fecha) ?? DateTime.now();
    if (inicial.isBefore(first)) inicial = first;
    if (inicial.isAfter(last)) inicial = last;
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: first,
      lastDate: last,
    );
    if (seleccionada != null) {
      onFechaChange(formatDate(seleccionada));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 2),
          child: Text(
            etiqueta,
            style: const TextStyle(fontSize: 13, color: AppColors.brown),
          ),
        ),
        InkWell(
          onTap: () => _elegir(context),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.brown),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.brown),
              ),
            ),
            child: Text(
              fecha.isEmpty ? 'AAAA-MM-DD' : fecha,
              style: TextStyle(
                fontSize: 14,
                color: fecha.isEmpty
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DescripcionCampo extends StatelessWidget {
  final String valor;
  final ValueChanged<String> onChanged;

  const DescripcionCampo(this.valor, {super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 2),
          child: Row(
            children: const [
              Text(
                'Descripción',
                style: TextStyle(fontSize: 13, color: AppColors.brown),
              ),
              SizedBox(width: 6),
              Text(
                'Opcional',
                style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        TextFormField(
          initialValue: valor,
          onChanged: onChanged,
          minLines: 2,
          maxLines: 3,
          cursorColor: AppColors.brown,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Descripción',
            hintStyle: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.brown),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.brown),
            ),
          ),
        ),
      ],
    );
  }
}
