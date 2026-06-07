import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';

class ApiService {
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveSession(String token, String idUsuario, String email, String rol) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('idUsuario', idUsuario);
    await prefs.setString('email', email);
    await prefs.setString('rol', rol);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  static Map<String, String> _headers({String? token}) => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  // Intenta la petición en master; si falla por red o 5xx, reintenta en backup.
  static Future<http.Response> _get(String path, {String? token}) async {
    try {
      final res = await http
          .get(Uri.parse('$kApiBase$path'), headers: _headers(token: token))
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 500) return res;
    } on SocketException catch (_) {
    } on Exception catch (_) {}
    return http
        .get(Uri.parse('$kApiBackup$path'), headers: _headers(token: token))
        .timeout(const Duration(seconds: 60));
  }

  static Future<http.Response> _post(String path, Map<String, dynamic> body, {String? token}) async {
    final encoded = jsonEncode(body);
    try {
      final res = await http
          .post(Uri.parse('$kApiBase$path'), headers: _headers(token: token), body: encoded)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 500) return res;
    } on SocketException catch (_) {
    } on Exception catch (_) {}
    return http
        .post(Uri.parse('$kApiBackup$path'), headers: _headers(token: token), body: encoded)
        .timeout(const Duration(seconds: 60));
  }

  static Future<http.Response> _put(String path, Map<String, dynamic> body, {String? token}) async {
    final encoded = jsonEncode(body);
    try {
      final res = await http
          .put(Uri.parse('$kApiBase$path'), headers: _headers(token: token), body: encoded)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode < 500) return res;
    } on SocketException catch (_) {
    } on Exception catch (_) {}
    return http
        .put(Uri.parse('$kApiBackup$path'), headers: _headers(token: token), body: encoded)
        .timeout(const Duration(seconds: 60));
  }

  // ── Auth ──────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _post('/api/usuarios/login', {'email': email, 'password': password});
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) return data;
    throw data['message'] ?? 'Error al iniciar sesión';
  }

  static Future<Map<String, dynamic>> registro(Map<String, String> body) async {
    final res = await _post('/api/usuarios/registro', body);
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 || res.statusCode == 201) return data;
    throw data['message'] ?? 'Error al registrarse';
  }

  // ── Productos ─────────────────────────────────────────────────────

  static Future<List<dynamic>> getProductos() async {
    final token = await getToken();
    final res = await _get('/api/productos', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'Error al cargar productos';
  }

  static Future<Map<String, dynamic>> getProducto(int id) async {
    final token = await getToken();
    final res = await _get('/api/productos/$id', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'Producto no encontrado';
  }

  // ── Compras ───────────────────────────────────────────────────────

  static Future<List<dynamic>> getComprasUsuario(String idUsuario) async {
    final token = await getToken();
    final res = await _get('/api/compras/usuario/$idUsuario', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'Error al cargar las compras';
  }

  static Future<Map<String, dynamic>> getDetalleCompra(int numeroFactura) async {
    final token = await getToken();
    final res = await _get('/api/compras/$numeroFactura', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'Error al cargar el detalle de la compra';
  }

  static Future<Map<String, dynamic>> realizarCompra(Map<String, dynamic> body) async {
    final token = await getToken();
    final res = await _post('/api/compras', body, token: token);
    final data = jsonDecode(res.body);
    if (res.statusCode == 200 || res.statusCode == 201) return data;
    throw data['message'] ?? 'Error al realizar la compra';
  }

  // ── Perfil ────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> getPerfil(String idUsuario) async {
    final token = await getToken();
    final res = await _get('/api/usuarios/$idUsuario', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'No se pudo cargar el perfil';
  }

  static Future<Map<String, dynamic>> actualizarPerfil(
    String idUsuario,
    Map<String, dynamic> body,
  ) async {
    final token = await getToken();
    final res = await _put('/api/usuarios/$idUsuario/perfil', body, token: token);
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) return data;
    throw data['message'] ?? 'Error al actualizar el perfil';
  }

  // ── Facturación ───────────────────────────────────────────────────

  static Future<String> getFacturaXml(int idCompra) async {
    final token = await getToken();
    final res = await _post('/api/facturacion', {'idCompra': idCompra}, token: token);
    if (res.statusCode == 200) return res.body;
    throw 'Error al obtener la factura XML';
  }

  static Future<List<int>> descargarFacturaXml(int idCompra) async {
    final token = await getToken();
    final res = await _post('/api/facturacion/descargar', {'idCompra': idCompra}, token: token);
    if (res.statusCode == 200) return res.bodyBytes;
    throw 'Error al descargar la factura XML';
  }

  static Future<Map<String, dynamic>> getFacturaConsultar(int idCompra) async {
    final token = await getToken();
    final res = await _get('/api/facturacion/consultar/$idCompra', token: token);
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw 'Error al consultar el comprobante';
  }
}
