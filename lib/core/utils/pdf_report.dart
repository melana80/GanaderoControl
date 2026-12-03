import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../models/animal.dart';
import '../../models/finanza.dart';
import '../../models/produccion.dart';
import 'formatters.dart';

class ReportePdf {
  ReportePdf._();

  static final PdfColor _header = PdfColor.fromHex('#E67E22');
  static final PdfColor _text = PdfColor.fromHex('#2C2C2C');
  static final PdfColor _secondary = PdfColor.fromHex('#7A7A7A');
  static final PdfColor _rowAlt = PdfColor.fromHex('#F5F0EB');

  static Future<Uint8List> generar(
    List<Animal> animales,
    List<Produccion> producciones,
    List<Finanza> finanzas,
  ) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
    final tema = pw.ThemeData.withFont(base: regular, bold: bold);

    final documento = pw.Document();
    final ahora = DateTime.now();
    final fecha =
        '${ahora.day.toString().padLeft(2, '0')}/${ahora.month.toString().padLeft(2, '0')}/${ahora.year}';

    documento.addPage(
      pw.MultiPage(
        theme: tema,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Text(
            'Reporte Ganadero Control',
            style: pw.TextStyle(
              color: _header,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Generado: $fecha',
            style: pw.TextStyle(color: _secondary, fontSize: 11),
          ),
          pw.SizedBox(height: 18),
          _seccion('1. Inventario de Animales (${animales.length})'),
          pw.SizedBox(height: 8),
          _tablaInventario(animales),
          pw.SizedBox(height: 20),
          _seccion('2. Producción de Leche'),
          pw.SizedBox(height: 8),
          ..._resumenProduccion(producciones, animales),
          pw.SizedBox(height: 20),
          _seccion('3. Finanzas'),
          pw.SizedBox(height: 8),
          ..._resumenFinanzas(finanzas),
        ],
      ),
    );

    return documento.save();
  }

  static pw.Widget _seccion(String titulo) {
    return pw.Text(
      titulo,
      style: pw.TextStyle(
        color: _header,
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
      ),
    );
  }

  static pw.Widget _tablaInventario(List<Animal> animales) {
    final rows = <pw.TableRow>[
      _fila(const [
        'Código',
        'Nombre',
        'Raza',
        'Tipo',
        'Peso',
        'Estado',
      ], header: true),
    ];

    for (var i = 0; i < animales.length; i++) {
      final a = animales[i];
      rows.add(
        _fila([
          a.codigo.isEmpty ? '-' : a.codigo,
          a.nombre.isEmpty ? '-' : _limitar(a.nombre, 14),
          a.raza.isEmpty ? '-' : _limitar(a.raza, 12),
          a.tipo,
          '${a.pesoActual} kg',
          a.activo ? 'Activo' : 'Inactivo',
        ], alternate: i % 2 == 1),
      );
    }

    return pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(1.2),
        1: pw.FlexColumnWidth(1.6),
        2: pw.FlexColumnWidth(1.3),
        3: pw.FlexColumnWidth(1),
        4: pw.FlexColumnWidth(1),
        5: pw.FlexColumnWidth(1),
      },
      children: rows,
    );
  }

  static List<pw.Widget> _resumenProduccion(
    List<Produccion> producciones,
    List<Animal> animales,
  ) {
    final totalLitros = producciones.fold<double>(
      0,
      (sum, p) => sum + p.litros,
    );
    final promedio = producciones.isEmpty
        ? 0.0
        : totalLitros / producciones.length;
    final ultimos = producciones.take(10).toList();

    final widgets = <pw.Widget>[
      _texto('Total de registros: ${producciones.length}'),
      _texto('Total producido: ${oneDecimal(totalLitros)} litros'),
      _texto('Promedio por registro: ${oneDecimal(promedio)} litros'),
    ];

    if (ultimos.isNotEmpty) {
      widgets.add(pw.SizedBox(height: 10));
      widgets.add(
        pw.Text(
          'Últimos registros:',
          style: pw.TextStyle(
            color: _text,
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );
      widgets.add(pw.SizedBox(height: 6));
      final rows = <pw.TableRow>[
        _fila(const ['Animal', 'Fecha', 'Turno', 'Litros'], header: true),
      ];
      for (var i = 0; i < ultimos.length; i++) {
        final p = ultimos[i];
        final animal = animales.where((a) => a.id == p.animalId).toList();
        final codigo = animal.isEmpty ? '#${p.animalId}' : animal.first.codigo;
        rows.add(
          _fila([
            codigo,
            p.fecha,
            p.turno,
            '${p.litros} L',
          ], alternate: i % 2 == 1),
        );
      }
      widgets.add(
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(1.5),
            1: pw.FlexColumnWidth(1.5),
            2: pw.FlexColumnWidth(1.2),
            3: pw.FlexColumnWidth(1),
          },
          children: rows,
        ),
      );
    }

    return widgets;
  }

  static List<pw.Widget> _resumenFinanzas(List<Finanza> finanzas) {
    final ingresos = finanzas
        .where((f) => f.tipo.toLowerCase() == 'ingreso')
        .fold<double>(0, (sum, f) => sum + f.monto);
    final gastos = finanzas
        .where((f) => f.tipo.toLowerCase() == 'gasto')
        .fold<double>(0, (sum, f) => sum + f.monto);
    final utilidad = ingresos - gastos;

    return [
      _texto('Total ingresos: ${money(ingresos)}'),
      _texto('Total gastos: ${money(gastos)}'),
      _texto('Utilidad neta: ${money(utilidad)}', bold: true),
      _texto('Movimientos registrados: ${finanzas.length}'),
    ];
  }

  static pw.Widget _texto(String valor, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Text(
        valor,
        style: pw.TextStyle(
          color: _text,
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.TableRow _fila(
    List<String> valores, {
    bool header = false,
    bool alternate = false,
  }) {
    return pw.TableRow(
      decoration: alternate
          ? pw.BoxDecoration(color: _rowAlt)
          : const pw.BoxDecoration(),
      children: valores.map((valor) {
        return pw.Container(
          color: header ? _header : null,
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
          child: pw.Text(
            valor,
            style: pw.TextStyle(
              color: header ? PdfColors.white : _text,
              fontSize: header ? 9 : 8,
              fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );
      }).toList(),
    );
  }

  static String _limitar(String texto, int maximo) {
    if (texto.length <= maximo) return texto;
    return texto.substring(0, maximo);
  }
}
