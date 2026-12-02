import 'dart:convert';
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

  static Future<List<dynamic>> products() async {
    final res = await http
        .get(Uri.parse('$baseUrl/products'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw 'Could not load products';
    return jsonDecode(res.body) as List<dynamic>;
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await storage.read(key: 'token');
    if (token == null) throw 'Please log in again';
    return {'Authorization': 'Bearer $token'};
  }

  static Future<void> addToCart(int productId, int quantity) async {
    final res = await http
        .put(
          Uri.parse('$baseUrl/cart/$productId'),
          headers: {
            ...await _authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'quantity': quantity}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode == 400) throw jsonDecode(res.body)['detail'];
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

  static Future<int> placeOrder(String address) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/orders'),
          headers: {
            ...await _authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'address': address}),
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
          }),
        )
        .timeout(const Duration(seconds: 45));
    if (res.statusCode == 401) throw 'Please log in again';
    if (res.statusCode == 502) throw 'AI is busy. Please try again.';
    if (res.statusCode == 422) throw 'Write at least 3 characters';
    if (res.statusCode != 200) throw 'Could not get suggestions';
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
