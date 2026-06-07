import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/constants.dart';
import '../core/api_service.dart';
import '../core/cart_manager.dart';

Future<void> mostrarFacturaSheet(
  BuildContext context, {
  required dynamic numeroFactura,
  required List<CartItem> items,
  required double total,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FacturaSheet(
      numeroFactura: numeroFactura,
      items: items,
      total: total,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom sheet principal: muestra el resumen de compra
// ─────────────────────────────────────────────────────────────────────────────
class _FacturaSheet extends StatelessWidget {
  final dynamic numeroFactura;
  final List<CartItem> items;
  final double total;
  const _FacturaSheet({required this.numeroFactura, required this.items, required this.total});

  void _abrirVistaFactura(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FacturaHtmlModal(numeroFactura: numeroFactura, items: items, total: total),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalConIva = total * 1.12;
    final screenH     = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(children: [
        // Handle
        Center(child: Container(
          margin: const EdgeInsets.only(top: 12),
          width: 40, height: 4,
          decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
        )),

        // Header teal
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E6B7A), Color(0xFF2A7F8F)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 36),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('¡Compra exitosa!',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Factura #$numeroFactura',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
            ])),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 18),
              ),
            ),
          ]),
        ),

        // Contenido scrollable
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Tabla de productos
              Container(
                decoration: BoxDecoration(
                  color: kBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(children: [
                  // Cabecera tabla
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: kTeal.withValues(alpha: 0.08),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: const Row(children: [
                      Expanded(flex: 3, child: Text('PRODUCTO',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: kTextGrey, letterSpacing: 0.5))),
                      Expanded(child: Text('CANT.',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: kTextGrey),
                        textAlign: TextAlign.center)),
                      Expanded(child: Text('TOTAL',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: kTextGrey),
                        textAlign: TextAlign.right)),
                    ]),
                  ),
                  // Filas
                  ...items.asMap().entries.map((e) {
                    final i    = e.key;
                    final item = e.value;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: i % 2 == 0 ? Colors.white : kBackground,
                        border: Border(top: BorderSide(color: Colors.grey.shade100)),
                      ),
                      child: Row(children: [
                        Expanded(flex: 3, child: Text(item.nombre,
                          style: const TextStyle(fontSize: 13, color: kTextDark, fontWeight: FontWeight.w500),
                          maxLines: 2, overflow: TextOverflow.ellipsis)),
                        Expanded(child: Text('×${item.cantidad}',
                          style: const TextStyle(color: kTextGrey, fontSize: 13),
                          textAlign: TextAlign.center)),
                        Expanded(child: Text('\$${item.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: kTextDark, fontSize: 13),
                          textAlign: TextAlign.right)),
                      ]),
                    );
                  }),
                ]),
              ),
              const SizedBox(height: 14),

              // Totales
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(children: [
                  _row('Subtotal', '\$${total.toStringAsFixed(2)}'),
                  const SizedBox(height: 6),
                  _row('IVA (12%)', '\$${(total * 0.12).toStringAsFixed(2)}'),
                  Divider(height: 16, color: Colors.grey.shade300),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('TOTAL CON IVA',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kTextDark)),
                      Text('\$${totalConIva.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: kTeal)),
                    ],
                  ),
                ]),
              ),
              const SizedBox(height: 20),
            ]),
          ),
        ),

        // Botones fijos
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
          child: Column(children: [
            // Ver factura (abre modal con HTML + opción PDF)
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _abrirVistaFactura(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kTeal, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 20),
                label: const Text('Ver factura',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 10),
            // Seguir comprando
            SizedBox(
              width: double.infinity, height: 50,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kTeal,
                  side: const BorderSide(color: kTeal, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 20),
                label: const Text('Seguir comprando',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _row(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: kTextGrey, fontSize: 13)),
      Text(value,  style: const TextStyle(fontWeight: FontWeight.w600, color: kTextDark, fontSize: 13)),
    ],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Segundo modal: Comprobante de la API + botón descargar PDF
// ─────────────────────────────────────────────────────────────────────────────
class _FacturaHtmlModal extends StatefulWidget {
  final dynamic numeroFactura;
  final List<CartItem> items;
  final double total;
  const _FacturaHtmlModal({required this.numeroFactura, required this.items, required this.total});

  @override
  State<_FacturaHtmlModal> createState() => _FacturaHtmlModalState();
}

class _FacturaHtmlModalState extends State<_FacturaHtmlModal> {
  bool _cargando    = true;
  bool _descargando = false;
  Map<String, dynamic>? _comprobante;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarComprobante();
  }

  Future<void> _cargarComprobante() async {
    try {
      final data = await ApiService.getFacturaConsultar(
        int.tryParse('${widget.numeroFactura}') ?? widget.numeroFactura,
      );
      setState(() { _comprobante = data; _cargando = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<List<int>> _generarPdf() async {
    final doc         = pw.Document();
    final totalConIva = widget.total * 1.12;
    final colorTeal   = PdfColor.fromHex('2A7F8F');
    final colorGrey   = PdfColor.fromHex('6B7A8D');
    final colorDark   = PdfColor.fromHex('1A2F40');
    final colorBg     = PdfColor.fromHex('F4F7F9');
    final fecha       = DateTime.now();
    final fechaStr    = '${fecha.day.toString().padLeft(2,'0')}/'
                        '${fecha.month.toString().padLeft(2,'0')}/'
                        '${fecha.year}';

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: pw.BoxDecoration(color: colorTeal, borderRadius: pw.BorderRadius.circular(10)),
          child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('TechStore360', style: pw.TextStyle(color: PdfColors.white, fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 2),
              pw.Text('Comprobante de compra', style: pw.TextStyle(color: const PdfColor(1,1,1,0.7), fontSize: 11)),
            ]),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text('Factura #${widget.numeroFactura}', style: pw.TextStyle(color: PdfColors.white, fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 3),
              pw.Text('Fecha: $fechaStr', style: pw.TextStyle(color: const PdfColor(1,1,1,0.7), fontSize: 10)),
            ]),
          ]),
        ),
        pw.SizedBox(height: 24),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          color: colorBg,
          child: pw.Row(children: [
            pw.Expanded(flex: 5, child: pw.Text('PRODUCTO', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: colorGrey))),
            pw.SizedBox(width: 40, child: pw.Text('CANT.', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: colorGrey), textAlign: pw.TextAlign.center)),
            pw.SizedBox(width: 70, child: pw.Text('P. UNIT.', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: colorGrey), textAlign: pw.TextAlign.right)),
            pw.SizedBox(width: 70, child: pw.Text('SUBTOTAL', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: colorGrey), textAlign: pw.TextAlign.right)),
          ]),
        ),
        ...widget.items.asMap().entries.map((e) => pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: e.key % 2 == 0 ? PdfColors.white : colorBg,
          child: pw.Row(children: [
            pw.Expanded(flex: 5, child: pw.Text(e.value.nombre, style: pw.TextStyle(fontSize: 11, color: colorDark))),
            pw.SizedBox(width: 40, child: pw.Text('${e.value.cantidad}', style: pw.TextStyle(fontSize: 11, color: colorGrey), textAlign: pw.TextAlign.center)),
            pw.SizedBox(width: 70, child: pw.Text('\$${e.value.precio.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, color: colorGrey), textAlign: pw.TextAlign.right)),
            pw.SizedBox(width: 70, child: pw.Text('\$${e.value.subtotal.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: colorDark), textAlign: pw.TextAlign.right)),
          ]),
        )),
        pw.SizedBox(height: 20),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Container(
            width: 230,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(color: colorBg, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Column(children: [
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('Subtotal (sin IVA)', style: pw.TextStyle(fontSize: 11, color: colorGrey)),
                pw.Text('\$${widget.total.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, color: colorDark)),
              ]),
              pw.SizedBox(height: 5),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('IVA (12%)', style: pw.TextStyle(fontSize: 11, color: colorGrey)),
                pw.Text('\$${(widget.total * 0.12).toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, color: colorDark)),
              ]),
              pw.Divider(color: colorGrey, thickness: 0.5),
              pw.SizedBox(height: 4),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('TOTAL CON IVA', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: colorDark)),
                pw.Text('\$${totalConIva.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: colorTeal)),
              ]),
            ]),
          ),
        ),
        pw.Spacer(),
        pw.Divider(color: colorBg),
        pw.SizedBox(height: 6),
        pw.Center(child: pw.Text('Gracias por su compra — TechStore360', style: pw.TextStyle(fontSize: 10, color: colorGrey))),
      ]),
    ));
    return doc.save();
  }

  Future<void> _descargar() async {
    setState(() => _descargando = true);
    try {
      final pdfBytes = await _generarPdf();
      final dir      = await getTemporaryDirectory();
      final file     = File('${dir.path}/factura-${widget.numeroFactura}.pdf');
      await file.writeAsBytes(pdfBytes);
      final result   = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        throw Exception('No se pudo abrir el PDF: ${result.message}');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $e'),
        backgroundColor: kError,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } finally {
      if (mounted) setState(() => _descargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final bottom  = MediaQuery.of(context).padding.bottom;

    return Container(
      height: screenH * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(children: [
        // Handle
        Center(child: Container(
          margin: const EdgeInsets.only(top: 12, bottom: 4),
          width: 40, height: 4,
          decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
        )),
        // Barra de título
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 16, 10),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: kTeal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.receipt_long_outlined, color: kTeal, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Factura completa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextDark)),
              Text('Factura #${widget.numeroFactura}',
                style: const TextStyle(fontSize: 12, color: kTextGrey)),
            ])),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.close, color: Colors.grey.shade400),
            ),
          ]),
        ),
        Divider(height: 1, color: Colors.grey.shade100),

        // Comprobante / estado
        Expanded(child: _buildContenido()),

        // Botón descargar PDF
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, bottom + 16),
          child: SizedBox(
            width: double.infinity, height: 52,
            child: ElevatedButton.icon(
              onPressed: (_cargando || _error != null || _descargando) ? null : _descargar,
              style: ElevatedButton.styleFrom(
                backgroundColor: kTeal, foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade200,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              icon: _descargando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.picture_as_pdf_outlined, size: 20),
              label: Text(
                _descargando ? 'Generando PDF...' : 'Descargar factura PDF',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildContenido() {
    if (_cargando) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(color: kTeal),
        SizedBox(height: 14),
        Text('Cargando comprobante...', style: TextStyle(color: kTextGrey, fontSize: 13)),
      ]));
    }
    if (_error != null) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, color: kError, size: 44),
          const SizedBox(height: 12),
          const Text('No se pudo cargar el comprobante',
            style: TextStyle(fontWeight: FontWeight.w700, color: kTextDark, fontSize: 15)),
          const SizedBox(height: 6),
          Text(_error!, style: const TextStyle(color: kTextGrey, fontSize: 12), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _cargarComprobante,
            style: ElevatedButton.styleFrom(backgroundColor: kTeal, foregroundColor: Colors.white),
            child: const Text('Reintentar'),
          ),
        ]),
      ));
    }
    if (_comprobante == null) return const SizedBox();

    final c = _comprobante!;
    final detalles = c['detalles'] as List? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Info general
        _ComprobanteCard(children: [
          _Fila('# Factura',  '#${c['numeroFactura'] ?? '—'}'),
          _Fila('Estado',     c['estado']?.toString() ?? '—'),
          _Fila('Fecha',      _formatFecha(c['createdAt']?.toString() ?? '')),
          _Fila('Total',      '\$${(double.tryParse('${c['totalCompra']}') ?? 0).toStringAsFixed(2)}'),
        ]),
        const SizedBox(height: 12),
        // Detalles
        if (detalles.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 8),
            child: Text('Productos', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextGrey)),
          ),
          ...detalles.map((d) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ComprobanteCard(children: [
              _Fila('Producto',  d['nombreProducto']?.toString() ?? 'ID ${d['idProducto']}'),
              _Fila('Cantidad',  '${d['cantidad'] ?? 1}'),
              _Fila('P. Unitario', '\$${(double.tryParse('${d['precioUnitario']}') ?? 0).toStringAsFixed(2)}'),
              _Fila('Subtotal',  '\$${(double.tryParse('${d['subtotal']}') ?? 0).toStringAsFixed(2)}', bold: true),
            ]),
          )),
        ],
      ]),
    );
  }

  String _formatFecha(String raw) {
    if (raw.isEmpty) return '—';
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}';
    } catch (_) { return raw; }
  }
}

class _ComprobanteCard extends StatelessWidget {
  final List<Widget> children;
  const _ComprobanteCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))],
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Column(children: children),
  );
}

class _Fila extends StatelessWidget {
  final String label;
  final String valor;
  final bool bold;
  const _Fila(this.label, this.valor, {this.bold = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: kTextGrey, fontWeight: FontWeight.w500)),
        Text(valor, style: TextStyle(fontSize: 13, color: kTextDark, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
      ],
    ),
  );
}
