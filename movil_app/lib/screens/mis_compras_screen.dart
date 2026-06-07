import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_service.dart';
import '../core/constants.dart';
import 'detalle_compra_screen.dart';

class MisComprasScreen extends StatefulWidget {
  const MisComprasScreen({super.key});

  @override
  State<MisComprasScreen> createState() => _MisComprasScreenState();
}

class _MisComprasScreenState extends State<MisComprasScreen> {
  List<dynamic> _compras = [];
  bool   _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() { _loading = true; _error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final idUsuario = prefs.getString('idUsuario') ?? '';
      if (idUsuario.isEmpty) throw 'Sesión no válida';
      final data = await ApiService.getComprasUsuario(idUsuario);
      setState(() => _compras = data);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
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
        title: const Text('Mis Compras', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _cargar,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kTeal))
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _cargar)
              : _compras.isEmpty
                  ? const _EmptyView()
                  : RefreshIndicator(
                      onRefresh: _cargar,
                      color: kTeal,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        itemCount: _compras.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _CompraCard(compra: _compras[i]),
                      ),
                    ),
    );
  }
}

class _CompraCard extends StatelessWidget {
  final dynamic compra;
  const _CompraCard({required this.compra});

  @override
  Widget build(BuildContext context) {
    final numero = compra['numeroFactura'];
    final total  = double.tryParse('${compra['totalCompra']}') ?? 0.0;
    final estado = (compra['estado'] ?? '').toString();
    final fecha  = _formatFecha(compra['createdAt']?.toString() ?? '');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            // Ícono de factura
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: kTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_long_outlined, color: kTeal, size: 22),
            ),
            const SizedBox(width: 14),
            // Datos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Factura #$numero', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kTextDark)),
                  const SizedBox(height: 3),
                  Text(fecha, style: const TextStyle(fontSize: 12, color: kTextGrey)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _EstadoChip(estado: estado),
                      const Spacer(),
                      Text('\$${total.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kTeal)),
                    ],
                  ),
                ],
              ),
            ),
            // Botón ver detalle
            IconButton(
              tooltip: 'Ver detalle',
              icon: const Icon(Icons.remove_red_eye_outlined, color: kTeal, size: 22),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DetalleCompraScreen(numeroFactura: numero)),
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

class _EstadoChip extends StatelessWidget {
  final String estado;
  const _EstadoChip({required this.estado});

  @override
  Widget build(BuildContext context) {
    final esAbierta = estado.toUpperCase() == 'ABIERTA';
    final color = esAbierta ? const Color(0xFF2E7D32) : kTextGrey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(estado, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, color: kError, size: 48),
        const SizedBox(height: 12),
        Text(error, style: const TextStyle(color: kTextGrey), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: onRetry,
          style: ElevatedButton.styleFrom(backgroundColor: kTeal, foregroundColor: Colors.white),
          child: const Text('Reintentar'),
        ),
      ],
    ),
  );
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.shopping_bag_outlined, size: 64, color: kTeal.withValues(alpha: 0.4)),
        const SizedBox(height: 16),
        const Text('Aún no tienes compras', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTextGrey)),
        const SizedBox(height: 6),
        const Text('¡Explora nuestros productos!', style: TextStyle(fontSize: 13, color: kTextGrey)),
      ],
    ),
  );
}
