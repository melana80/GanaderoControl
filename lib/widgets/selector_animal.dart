import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/animal.dart';

class SelectorAnimal extends StatelessWidget {
  final String seleccionado;
  final List<Animal> animales;
  final ValueChanged<String> onSelect;

  const SelectorAnimal({
    super.key,
    required this.seleccionado,
    required this.animales,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelect,
      itemBuilder: (context) => [
        ...animales.map(
          (a) => PopupMenuItem<String>(
            value: a.id,
            child: Text(a.nombre.isEmpty ? a.codigo : a.nombre),
          ),
        ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.brown),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                seleccionado,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.brown),
          ],
        ),
      ),
    );
  }
}
