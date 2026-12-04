import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class Api {
  // 10.0.2.2 reaches your PC from the Android emulator
  static const baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
  static const storage = FlutterSecureStorage();

  static Future<void> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          body: {'username': email, 'password': password},
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Wrong email or password';
    if (res.statusCode != 200) throw 'Login failed (${res.statusCode})';
    await storage.write(
      key: 'token',
      value: jsonDecode(res.body)['access_token'],
    );
  }

  static Future<void> signup(String name, String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/signup'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 409) throw 'Email already registered';
    if (res.statusCode == 422) {
      throw 'Check your details (password needs 8+ characters)';
    }
    if (res.statusCode != 201) throw 'Signup failed (${res.statusCode})';
  }

  static Future<bool> hasToken() async =>
      await storage.read(key: 'token') != null;

  static Future<void> logout() async {
    await storage.delete(key: 'token');
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  static Future<List<dynamic>> products() async {
    final res = await http
        .get(Uri.parse('$baseUrl/products'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw 'Could not load products';
    return jsonDecode(res.body) as List<dynamic>;
  }

  static Future<Map<String, dynamic>> product(int id) async {
    final res = await http
        .get(Uri.parse('$baseUrl/products/$id'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) throw 'Product not found';
    if (res.statusCode != 200) throw 'Could not load product';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await storage.read(key: 'token');
    if (token == null) throw 'Please log in again';
    return {'Authorization': 'Bearer $token'};
  }

  static Future<void> addToCart(
    int productId,
    int quantity, {
    String? message,
  }) async {
    final res = await http
        .put(
          Uri.parse('$baseUrl/cart/$productId'),
          headers: {
            ...await _authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'quantity': quantity,
            if (message != null && message.isNotEmpty)
              'custom_message': message,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode == 400) throw jsonDecode(res.body)['detail'];
    if (res.statusCode == 422) throw 'Message must be 200 characters or fewer';
    if (res.statusCode != 200) throw 'Could not update cart';
  }

  static Future<Map<String, dynamic>> cart() async {
    final res = await http
        .get(Uri.parse('$baseUrl/cart'), headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode != 200) throw 'Could not load cart';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<void> removeFromCart(int productId) async {
    final res = await http
        .delete(
          Uri.parse('$baseUrl/cart/$productId'),
          headers: await _authHeaders(),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 204) throw 'Could not remove item';
  }

  static Future<int> placeOrder(String address, bool giftWrap) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/orders'),
          headers: {
            ...await _authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'address': address, 'gift_wrap': giftWrap}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 400 || res.statusCode == 422) {
      throw 'Check your cart and address (at least 10 characters)';
    }
    if (res.statusCode != 201) throw 'Could not place order';
    return jsonDecode(res.body)['order_id'] as int;
  }

  static Future<Map<String, dynamic>> chat(
    String message,
    double? maxPrice,
    List<Map<String, String>> history,
  ) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/chat'),
          headers: {
            ...await _authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'message': message,
            if (maxPrice != null) 'max_price': maxPrice,
            'history': history,
          }),
        )
        .timeout(const Duration(seconds: 45));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode == 502) throw 'AI is busy. Please try again.';
    if (res.statusCode == 422) throw 'Write at least 3 characters';
    if (res.statusCode != 200) throw 'Could not get suggestions';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<List<dynamic>> orders() async {
    final res = await http
        .get(Uri.parse('$baseUrl/orders'), headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode != 200) throw 'Could not load orders';
    return jsonDecode(res.body) as List<dynamic>;
  }

  static Future<Map<String, dynamic>> orderDetail(int id) async {
    final res = await http
        .get(Uri.parse('$baseUrl/orders/$id'), headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) throw 'Order not found';
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode != 200) throw 'Could not load order';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<bool> isAdmin() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/auth/me'), headers: await _authHeaders())
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return false;
      return jsonDecode(res.body)['is_admin'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<dynamic> _adminSend(
    String method,
    String path, [
    Object? body,
  ]) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'));
    req.headers.addAll({
      ...await _authHeaders(),
      'Content-Type': 'application/json',
    });
    if (body != null) req.body = jsonEncode(body);
    final streamed = await req.send().timeout(const Duration(seconds: 10));
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode == 403) throw 'Admins only';
    if (res.statusCode == 422) throw 'Please check the details you entered';
    if (res.statusCode >= 400) {
      final d = res.body.isNotEmpty ? jsonDecode(res.body)['detail'] : null;
      throw d is String ? d : 'Request failed (${res.statusCode})';
    }
    return res.body.isEmpty ? null : jsonDecode(res.body);
  }

  static Future<void> saveProduct(Map<String, dynamic> data, {int? id}) =>
      _adminSend(
        id == null ? 'POST' : 'PUT',
        id == null ? '/admin/products' : '/admin/products/$id',
        data,
      );

  static Future<List<dynamic>> adminOrders() async =>
      await _adminSend('GET', '/admin/orders') as List<dynamic>;

  static Future<Map<String, dynamic>> adminOrder(int id) async =>
      await _adminSend('GET', '/admin/orders/$id') as Map<String, dynamic>;

  static Future<void> setOrderStatus(int id, String status) =>
      _adminSend('PATCH', '/admin/orders/$id/status', {'status': status});

  static Future<Map<String, dynamic>> me() async {
    final res = await http
        .get(Uri.parse('$baseUrl/auth/me'), headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode != 200) throw 'Could not load profile';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<void> firebaseLogin(String idToken, {String? name}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/auth/firebase'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id_token': idToken,
            if (name != null && name.isNotEmpty) 'name': name,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode == 401) throw 'Sign-in could not be verified';
    if (res.statusCode == 409)
      throw 'This account conflicts with an existing one';
    if (res.statusCode != 200) throw 'Sign-in failed (${res.statusCode})';
    await storage.write(
      key: 'token',
      value: jsonDecode(res.body)['access_token'],
    );
  }
}
