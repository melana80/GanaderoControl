import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.accent = AppColors.orange,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoadingContent extends StatelessWidget {
  const LoadingContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.orange),
    );
  }
}

class ErrorContent extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorContent(this.message, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final icon = switch (message) {
      _ when message.startsWith('Error de conexión') => Icons.wifi_off,
      _ when message.startsWith('Error de permisos') => Icons.lock_outline,
      _ when message.startsWith('Error de validación') => Icons.rule_outlined,
      _ when message.startsWith('Sesión expirada') =>
        Icons.account_circle_outlined,
      _ => Icons.error_outline,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.danger, fontSize: 14),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyContent extends StatelessWidget {
  final String message;

  const EmptyContent(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inbox_outlined,
              size: 42,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class EstadoBadge extends StatelessWidget {
  final bool activo;
  final String motivo;

  const EstadoBadge({super.key, required this.activo, this.motivo = ''});

  @override
  Widget build(BuildContext context) {
    final etiqueta = activo ? 'Activo' : (motivo.isEmpty ? 'Inactivo' : motivo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: activo ? AppColors.activoBg : AppColors.inactivoBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        etiqueta,
        style: TextStyle(
          fontSize: 10,
          color: activo ? AppColors.activoText : AppColors.inactivoText,
        ),
      ),
    );
  }
}

class EstadoReproBadge extends StatelessWidget {
  final String estado;

  const EstadoReproBadge(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = switch (estado) {
      'Ideal' => AppColors.success,
      'En gestión' => AppColors.orange,
      _ => AppColors.danger,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        estado,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class FotoAnimal extends StatelessWidget {
  final String? uri;
  final String sexo;
  final String? errorMessage;

  const FotoAnimal({
    super.key,
    this.uri,
    required this.sexo,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    Widget placeholder([String? message]) {
      final animalPlaceholder = Container(
        color: const Color(0xFFEDE3DD),
        alignment: Alignment.center,
        child: Text(
          sexo == 'Macho' ? '🐂' : '🐄',
          style: const TextStyle(fontSize: 30),
        ),
      );
      if (message == null || message.isEmpty) return animalPlaceholder;
      return Tooltip(
        message: message,
        child: Stack(
          fit: StackFit.expand,
          children: [
            animalPlaceholder,
            const Positioned(
              right: 2,
              bottom: 2,
              child: Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: Colors.deepOrange,
              ),
            ),
          ],
        ),
      );
    }

    final ruta = uri;
    if (ruta == null || ruta.isEmpty) return placeholder(errorMessage);

    final parsed = Uri.tryParse(ruta);
    if (parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return Image.network(
        ruta,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            placeholder(errorMessage ?? 'No se pudo cargar la fotografía.'),
      );
    }

    try {
      final archivo = File(ruta);
      if (!archivo.existsSync()) return placeholder();
      return Image.file(
        archivo,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder(),
      );
    } catch (_) {
      return placeholder();
    }
  }
}

class SeccionTitulo extends StatelessWidget {
  final String texto;

  const SeccionTitulo(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Text(
        texto,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class DatoFila extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const DatoFila(this.etiqueta, this.valor, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            valor,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
