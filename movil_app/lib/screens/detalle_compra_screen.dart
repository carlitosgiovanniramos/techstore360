import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../core/api_service.dart';
import '../core/constants.dart';

class DetalleCompraScreen extends StatefulWidget {
  final int numeroFactura;
  const DetalleCompraScreen({super.key, required this.numeroFactura});

  @override
  State<DetalleCompraScreen> createState() => _DetalleCompraScreenState();
}

class _DetalleCompraScreenState extends State<DetalleCompraScreen> {
  Map<String, dynamic>? _compra;
  bool    _loading     = true;
  bool    _descargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getDetalleCompra(widget.numeroFactura);
      setState(() => _compra = data);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _descargarXml() async {
    setState(() => _descargando = true);
    try {
      final bytes = await ApiService.descargarFacturaXml(widget.numeroFactura);
      final dir   = await getTemporaryDirectory();
      final file  = File('${dir.path}/factura-${widget.numeroFactura}.xml');
      await file.writeAsBytes(bytes);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        throw Exception('No se pudo abrir el archivo');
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
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kTeal,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Factura #${widget.numeroFactura}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kTeal))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: kError, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: kTextGrey), textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _cargar,
                        style: ElevatedButton.styleFrom(backgroundColor: kTeal, foregroundColor: Colors.white),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              : _compra == null
                  ? const SizedBox()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Encabezado de la compra ──────────────────
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 4))],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44, height: 44,
                                      decoration: BoxDecoration(color: kTeal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                      child: const Icon(Icons.receipt_long_outlined, color: kTeal, size: 22),
                                    ),
                                    const SizedBox(width: 14),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Factura #${_compra!['numeroFactura']}',
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTextDark)),
                                        const SizedBox(height: 2),
                                        Text(_formatFecha(_compra!['createdAt']?.toString() ?? ''),
                                            style: const TextStyle(fontSize: 12, color: kTextGrey)),
                                      ],
                                    ),
                                    const Spacer(),
                                    _EstadoChip(estado: _compra!['estado']?.toString() ?? ''),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                const Divider(height: 1, color: Color(0xFFEEF0F3)),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Total de la compra', style: TextStyle(fontSize: 14, color: kTextGrey, fontWeight: FontWeight.w600)),
                                    Text(
                                      '\$${(double.tryParse('${_compra!['totalCompra']}') ?? 0.0).toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTeal),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ── Título productos ─────────────────────────
                          Row(
                            children: [
                              Container(width: 3, height: 16, decoration: BoxDecoration(color: kTeal, borderRadius: BorderRadius.circular(2))),
                              const SizedBox(width: 8),
                              const Text('Productos', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextGrey, letterSpacing: 0.5)),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // ── Lista de detalles ────────────────────────
                          ...(_compra!['detalles'] as List? ?? []).map((d) => _DetalleItem(detalle: d)),

                          const SizedBox(height: 20),

                          // ── Pie con total ────────────────────────────
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              color: kTeal,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('TOTAL', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1)),
                                Text(
                                  '\$${(double.tryParse('${_compra!['totalCompra']}') ?? 0.0).toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // ── Botón descargar XML ──────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _descargando ? null : _descargarXml,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: kTeal,
                                disabledBackgroundColor: Colors.grey.shade200,
                                elevation: 0,
                                side: const BorderSide(color: kTeal, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: _descargando
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kTeal))
                                  : const Icon(Icons.download_outlined, size: 20),
                              label: Text(
                                _descargando ? 'Descargando...' : 'Descargar Factura XML',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }

  String _formatFecha(String raw) {
    if (raw.isEmpty) return '—';
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return raw;
    }
  }
}

class _DetalleItem extends StatelessWidget {
  final dynamic detalle;
  const _DetalleItem({required this.detalle});

  @override
  Widget build(BuildContext context) {
    final nombre   = detalle['nombreProducto'] ?? 'Producto';
    final imagen   = detalle['urlImagen'];
    final cantidad = detalle['cantidad'] ?? 1;
    final precio   = double.tryParse('${detalle['precioUnitario']}') ?? 0.0;
    final subtotal = double.tryParse('${detalle['subtotal']}') ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Imagen
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imagen != null
                  ? CachedNetworkImage(
                      imageUrl: imagen,
                      width: 58, height: 58,
                      fit: BoxFit.cover,
                      placeholder: (ctx, url) => _imgFallback(),
                      errorWidget: (ctx, url, err) => _imgFallback(),
                    )
                  : _imgFallback(),
            ),
            const SizedBox(width: 12),
            // Nombre + precio unit
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTextDark),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('\$${precio.toStringAsFixed(2)} c/u',
                      style: const TextStyle(fontSize: 12, color: kTextGrey)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Cantidad + subtotal
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: kTeal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Text('x$cantidad', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kTeal)),
                ),
                const SizedBox(height: 4),
                Text('\$${subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kTextDark)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgFallback() => Container(
    width: 58, height: 58, color: kBackground,
    child: const Center(child: Icon(Icons.devices_outlined, size: 26, color: kTeal)),
  );
}

class _EstadoChip extends StatelessWidget {
  final String estado;
  const _EstadoChip({required this.estado});

  @override
  Widget build(BuildContext context) {
    final esAbierta = estado.toUpperCase() == 'ABIERTA';
    final color = esAbierta ? const Color(0xFF2E7D32) : kTextGrey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(estado, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
    );
  }
}
