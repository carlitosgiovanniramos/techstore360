import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/constants.dart';
import '../core/api_service.dart';
import '../core/cart_manager.dart';
import 'factura_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});
  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> {
  bool _procesando = false;

  void _rebuild() => setState(() {});

  Future<void> _confirmarCompra() async {
    final items = CartManager.instance.items;
    if (items.isEmpty) return;

    setState(() => _procesando = true);
    try {
      final prefs       = await SharedPreferences.getInstance();
      final idUsuario   = prefs.getString('idUsuario') ?? '';

      final body = {
        'idUsuario': idUsuario,
        'detalles': items.map((i) => {
          'idProducto':     i.idProducto,
          'cantidad':       i.cantidad,
          'precioUnitario': i.precio,
        }).toList(),
      };

      final data = await ApiService.realizarCompra(body);
      final numeroFactura = data['numeroFactura'] ?? data['idCompra'] ?? data['id'];

      // Guardar items y total antes de limpiar
      final itemsCompra = List<CartItem>.from(CartManager.instance.items);
      final totalCompra = CartManager.instance.total;
      CartManager.instance.limpiar();
      if (!mounted) return;

      // Volver a productos y mostrar la factura como bottom sheet
      Navigator.pop(context);
      await mostrarFacturaSheet(
        context,
        numeroFactura: numeroFactura,
        items: itemsCompra,
        total: totalCompra,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: kError,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = CartManager.instance.items;
    final total = CartManager.instance.total;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kTeal,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          tooltip: 'Volver a productos',
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Mi carrito', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        actions: [
          if (items.isNotEmpty)
            TextButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('Vaciar carrito', style: TextStyle(fontWeight: FontWeight.w800)),
                  content: const Text('¿Eliminar todos los productos del carrito?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar', style: TextStyle(color: kTextGrey))),
                    ElevatedButton(
                      onPressed: () { CartManager.instance.limpiar(); setState(() {}); Navigator.pop(context); },
                      style: ElevatedButton.styleFrom(backgroundColor: kError, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Vaciar'),
                    ),
                  ],
                ),
              ),
              icon: const Icon(Icons.delete_outline, color: Colors.white70, size: 18),
              label: const Text('Vaciar', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: items.isEmpty
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_cart_outlined, size: 80, color: kTeal.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                const Text('Tu carrito está vacío', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kTextDark)),
                const SizedBox(height: 8),
                const Text('Agrega productos para continuar', style: TextStyle(color: kTextGrey)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: kTeal, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Volver a productos', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          )
        : Column(
            children: [
              // Lista de items
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (context2, i2) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _CartItemCard(item: items[i], onChanged: _rebuild),
                ),
              ),

              // Resumen y botón
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4))],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal (sin IVA)', style: TextStyle(color: kTextGrey, fontSize: 13)),
                        Text('\$${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, color: kTextDark, fontSize: 15)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('IVA (12%)', style: TextStyle(color: kTextGrey, fontSize: 13)),
                        Text('\$${(total * 0.12).toStringAsFixed(2)}', style: const TextStyle(color: kTextGrey, fontSize: 13)),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total con IVA', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kTextDark)),
                        Text('\$${(total * 1.12).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: kTeal)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _procesando ? null : _confirmarCompra,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kTeal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: _procesando
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_outline, size: 20),
                                SizedBox(width: 8),
                                Text('Confirmar compra', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              ],
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final VoidCallback onChanged;
  const _CartItemCard({required this.item, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Imagen
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: item.urlImagen != null
              ? CachedNetworkImage(imageUrl: item.urlImagen!, width: 64, height: 64, fit: BoxFit.cover,
                  errorWidget: (context2, url, err) => _imgFallback())
              : _imgFallback(),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: kTextDark), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('\$${item.precio.toStringAsFixed(2)} c/u', style: const TextStyle(color: kTextGrey, fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _qtyBtn(Icons.remove, () {
                      CartManager.instance.cambiarCantidad(item.idProducto, item.cantidad - 1);
                      onChanged();
                    }, disabled: item.cantidad <= 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        children: [
                          Text('${item.cantidad}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text('/ ${item.stock}', style: const TextStyle(fontSize: 9, color: kTextGrey)),
                        ],
                      ),
                    ),
                    _qtyBtn(
                      Icons.add,
                      item.cantidad < item.stock
                        ? () {
                            CartManager.instance.subirCantidad(item.idProducto);
                            onChanged();
                          }
                        : null,
                      disabled: item.cantidad >= item.stock,
                    ),
                    const Spacer(),
                    Text('\$${item.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800, color: kTeal, fontSize: 14)),
                  ],
                ),
              ],
            ),
          ),
          // Eliminar
          GestureDetector(
            onTap: () { CartManager.instance.eliminar(item.idProducto); onChanged(); },
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.delete_outline, color: kError.withValues(alpha: 0.7), size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback? onTap, {bool disabled = false}) => GestureDetector(
    onTap: disabled ? null : onTap,
    child: Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
        color: disabled ? Colors.grey.shade100 : kBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: disabled ? Colors.grey.shade200 : Colors.grey.shade300),
      ),
      child: Icon(icon, size: 16, color: disabled ? Colors.grey.shade400 : kTeal),
    ),
  );

  Widget _imgFallback() => Container(width: 64, height: 64, color: kBackground, child: const Icon(Icons.devices_outlined, color: kTeal));
}
