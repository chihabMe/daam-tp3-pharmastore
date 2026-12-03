import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/product.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  final ApiConfig _config = ApiConfig();

  // In-memory mock storage for fallback or mock mode
  static final List<User> _mockUsers = [
    const User(
      id: 1,
      name: "Dr. Amina Benali",
      email: "pharmacist@pharmastore.dz",
      role: "pharmacist",
      token: "mock_jwt_token_pharmacist_01",
    ),
    const User(
      id: 2,
      name: "Karim Mansouri",
      email: "client@pharmastore.dz",
      role: "client",
      token: "mock_jwt_token_client_02",
    ),
  ];

  static final List<Product> _mockProducts = [
    const Product(
      id: 1,
      name: "Paracetamol 500mg",
      description: "Analgesic and antipyretic for pain and fever relief.",
      price: 220.0,
      quantity: 85,
    ),
    const Product(
      id: 2,
      name: "Amoxicillin 1g",
      description:
          "Broad-spectrum beta-lactam antibiotic for bacterial infections.",
      price: 680.0,
      quantity: 34,
    ),
    const Product(
      id: 3,
      name: "Ibuprofen 400mg",
      description:
          "Nonsteroidal anti-inflammatory drug (NSAID) for pain and inflammation.",
      price: 310.0,
      quantity: 50,
    ),
    const Product(
      id: 4,
      name: "Cetirizine 10mg",
      description:
          "Second-generation antihistamine for seasonal and perennial allergies.",
      price: 420.0,
      quantity: 18,
    ),
    const Product(
      id: 5,
      name: "Vitamin C 1000mg",
      description: "Effervescent antioxidant tablet to support immune health.",
      price: 550.0,
      quantity: 60,
    ),
    const Product(
      id: 6,
      name: "Omeprazole 20mg",
      description:
          "Proton pump inhibitor for gastroesophageal reflux and ulcers.",
      price: 790.0,
      quantity: 12,
    ),
    const Product(
      id: 7,
      name: "Augmentin 1g",
      description: "Amoxicillin and clavulanic acid combination antibacterial.",
      price: 1150.0,
      quantity: 25,
    ),
    const Product(
      id: 8,
      name: "Ventolin Inhaler 100mcg",
      description:
          "Salbutamol bronchodilator for rapid relief of asthma symptoms.",
      price: 890.0,
      quantity: 8,
    ),
  ];
  static final Map<int, List<Map<String, dynamic>>> _mockOrders = {};
  static int _nextMockOrderId = 1;

  Map<String, String> _buildHeaders({String? token}) {
    final headers = {'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Check whether the REST API server is reachable
  Future<bool> checkHealth({String? baseUrl}) async {
    try {
      final url = (baseUrl ?? _config.baseUrl).trim().replaceFirst(
        RegExp(r'/+$'),
        '',
      );
      final uri = Uri.parse('$url/api/health');
      final response = await http.get(uri).timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Exercise 01: Login through REST API request
  Future<User> login({required String email, required String password}) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 600));
      final user = _mockUsers.firstWhere(
        (u) => u.email.toLowerCase() == email.trim().toLowerCase(),
        orElse: () => throw ApiException('Invalid email or password', 401),
      );
      if (password != "password123") {
        throw ApiException('Invalid email or password', 401);
      }
      return user;
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/login');
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return User.fromJson(data);
      } else if (response.statusCode == 401) {
        throw ApiException(
          data['error']?.toString() ?? 'Invalid email or password',
          401,
        );
      } else {
        throw ApiException(
          data['error']?.toString() ?? 'Login failed (${response.statusCode})',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException(
        'Cannot connect to REST API at ${_config.baseUrl}. Start it with `cd backend && docker compose up`.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    } on FormatException {
      throw ApiException('Unexpected server response format');
    }
  }

  /// Exercise 01: User Registration through REST API request
  Future<User> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (_mockUsers.any(
        (u) => u.email.toLowerCase() == email.trim().toLowerCase(),
      )) {
        throw ApiException('An account with this email already exists', 409);
      }
      final newUser = User(
        id: _mockUsers.length + 1,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        role: role.toLowerCase(),
        token: 'mock_token_${DateTime.now().millisecondsSinceEpoch}',
      );
      _mockUsers.add(newUser);
      return newUser;
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/register');
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({
              'name': name.trim(),
              'email': email.trim(),
              'password': password,
              'role': role.toLowerCase(),
            }),
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return User.fromJson(data);
      } else if (response.statusCode == 409) {
        throw ApiException(
          data['error']?.toString() ??
              'An account with this email already exists',
          409,
        );
      } else {
        throw ApiException(
          data['error']?.toString() ??
              'Registration failed (${response.statusCode})',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException(
        'Cannot connect to REST API at ${_config.baseUrl}. Start it with `cd backend && docker compose up`.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    } on TimeoutException {
      throw ApiException(
        'The registration request timed out. Check your API address and Wi-Fi connection.',
      );
    } on FormatException {
      throw ApiException('Unexpected server response format');
    }
  }

  /// Exercise 02, 03 & 08: Retrieve pharmaceutical products from REST API
  /// When [search] is provided, the backend uses a prepared statement and enforces a row limit.
  Future<List<Product>> getProducts({
    String? token,
    String? search,
    int? limit,
  }) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 300));
      var list = List<Product>.from(_mockProducts);
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        list = list
            .where(
              (p) =>
                  p.name.toLowerCase().contains(q) ||
                  p.description.toLowerCase().contains(q),
            )
            .take(limit ?? 20)
            .toList();
      }
      return list;
    }

    try {
      final queryParams = <String, String>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }
      if (limit != null) {
        queryParams['limit'] = '$limit';
      }
      final uri = Uri.parse('${_config.baseUrl}/api/products').replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final response = await http
          .get(uri, headers: _buildHeaders(token: token))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data
            .map((item) => Product.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw ApiException(
          'Failed to load products (${response.statusCode})',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException(
        'Cannot connect to REST API at ${_config.baseUrl}. Check server status.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 02: Add new product through REST API
  Future<Product> addProduct({
    required String name,
    required String description,
    required double price,
    required int quantity,
    String? token,
  }) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 500));
      final nextId = _mockProducts.isEmpty
          ? 1
          : (_mockProducts.map((p) => p.id).reduce((a, b) => a > b ? a : b) +
                1);
      final newProd = Product(
        id: nextId,
        name: name.trim(),
        description: description.trim(),
        price: price,
        quantity: quantity,
      );
      _mockProducts.insert(0, newProd);
      return newProd;
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/products');
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(token: token),
            body: jsonEncode({
              'name': name.trim(),
              'description': description.trim(),
              'price': price,
              'quantity': quantity,
            }),
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        return Product.fromJson(data);
      } else {
        throw ApiException(
          data['error']?.toString() ?? 'Failed to add product',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 02: Modify product through REST API
  Future<Product> updateProduct({
    required int id,
    required String name,
    required String description,
    required double price,
    required int quantity,
    String? token,
  }) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 500));
      final index = _mockProducts.indexWhere((p) => p.id == id);
      if (index == -1) throw ApiException('Product not found', 404);
      final updated = Product(
        id: id,
        name: name.trim(),
        description: description.trim(),
        price: price,
        quantity: quantity,
      );
      _mockProducts[index] = updated;
      return updated;
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/products/$id');
      final response = await http
          .put(
            uri,
            headers: _buildHeaders(token: token),
            body: jsonEncode({
              'name': name.trim(),
              'description': description.trim(),
              'price': price,
              'quantity': quantity,
            }),
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return Product.fromJson(data);
      } else {
        throw ApiException(
          data['error']?.toString() ?? 'Failed to update product',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 02: Delete product through REST API
  Future<bool> deleteProduct({required int id, String? token}) async {
    if (_config.useMockMode) {
      await Future.delayed(const Duration(milliseconds: 400));
      _mockProducts.removeWhere((p) => p.id == id);
      return true;
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/products/$id');
      final response = await http
          .delete(uri, headers: _buildHeaders(token: token))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        throw ApiException(
          data['error']?.toString() ?? 'Failed to delete product',
          response.statusCode,
        );
      }
    } on SocketException catch (_) {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  Future<Map<String, dynamic>> placeOrder({
    required List<Map<String, int>> items,
    required String token,
    String? deliveryAddress,
  }) async {
    if (_config.useMockMode) {
      final matchingUsers = _mockUsers.where(
        (candidate) => candidate.token == token,
      );
      final user = matchingUsers.isEmpty ? null : matchingUsers.first;
      if (user == null || !user.isClient) {
        throw ApiException(
          'Sign in as a mock client after enabling Mock Mode.',
        );
      }
      if (items.isEmpty) throw ApiException('Your cart is empty.');
      final requested = <int, int>{};
      for (final item in items) {
        final productId = item['product'];
        final quantity = item['quantity'];
        if (productId == null || quantity == null || quantity < 1) {
          throw ApiException(
            'Each order item needs a valid product and quantity.',
          );
        }
        requested[productId] = (requested[productId] ?? 0) + quantity;
      }
      final products = <int, Product>{};
      for (final entry in requested.entries) {
        final index = _mockProducts.indexWhere(
          (product) => product.id == entry.key,
        );
        if (index < 0 || _mockProducts[index].quantity < entry.value) {
          throw ApiException(
            'Medicine is unavailable or there is not enough stock.',
            409,
          );
        }
        products[entry.key] = _mockProducts[index];
      }
      final orderId = _nextMockOrderId++;
      final orderItems = <Map<String, dynamic>>[];
      var totalCents = 0;
      for (final entry in requested.entries) {
        final product = products[entry.key]!;
        final index = _mockProducts.indexWhere((item) => item.id == entry.key);
        _mockProducts[index] = product.copyWith(
          quantity: product.quantity - entry.value,
        );
        final unitCents = (product.price * 100).round();
        totalCents += unitCents * entry.value;
        orderItems.add({
          'id': orderItems.length + 1,
          'order': orderId,
          'product': product.id,
          'product_name': product.name,
          'quantity': entry.value,
          'unit_price': unitCents / 100,
        });
      }
      final order = <String, dynamic>{
        'id': orderId,
        'user': user.id,
        'total_price': totalCents / 100,
        'status': 'confirmed',
        'delivery_address': deliveryAddress ?? user.address,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'items': orderItems,
      };
      _mockOrders.putIfAbsent(user.id, () => []).insert(0, order);
      return order;
    }
    try {
      final response = await http
          .post(
            Uri.parse('${_config.baseUrl}/api/orders'),
            headers: _buildHeaders(token: token),
            body: jsonEncode({
              'items': items,
              if (deliveryAddress != null && deliveryAddress.trim().isNotEmpty)
                'delivery_address': deliveryAddress.trim(),
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) return data as Map<String, dynamic>;
      throw ApiException(
        data['error']?.toString() ?? 'Could not place order',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (error) {
      throw ApiException('Network connection error: ${error.message}');
    } on TimeoutException {
      throw ApiException('The order request timed out. Please try again.');
    } on FormatException {
      throw ApiException('Unexpected server response format');
    }
  }

  Future<List<Map<String, dynamic>>> getOrders({required String token}) async {
    if (_config.useMockMode) {
      final matchingUsers = _mockUsers.where(
        (candidate) => candidate.token == token,
      );
      final user = matchingUsers.isEmpty ? null : matchingUsers.first;
      if (user == null) {
        throw ApiException('Sign in again after enabling Mock Mode.');
      }
      return List.unmodifiable(_mockOrders[user.id] ?? const []);
    }
    try {
      final response = await http
          .get(
            Uri.parse('${_config.baseUrl}/api/orders'),
            headers: _buildHeaders(token: token),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return (data as List).cast<Map<String, dynamic>>();
      }
      throw ApiException(
        data['error']?.toString() ?? 'Could not load order history',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (error) {
      throw ApiException('Network connection error: ${error.message}');
    } on TimeoutException {
      throw ApiException('Loading order history timed out. Please try again.');
    } on FormatException {
      throw ApiException('Unexpected server response format');
    }
  }

  Future<void> logout({required String token, bool all = false}) async {
    if (_config.useMockMode) return;
    await http
        .post(
          Uri.parse('${_config.baseUrl}/api/logout'),
          headers: _buildHeaders(token: token),
          body: jsonEncode({'all': all}),
        )
        .timeout(const Duration(seconds: 8));
  }

  /// Exercise 07: Fetch authenticated user profile
  Future<User> getProfile({required String token}) async {
    if (_config.useMockMode) {
      return _mockUsers.firstWhere(
        (u) => u.token == token,
        orElse: () => throw ApiException('Unauthorized', 401),
      );
    }
    try {
      final response = await http
          .get(
            Uri.parse('${_config.baseUrl}/api/profile'),
            headers: _buildHeaders(token: token),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return User.fromJson(data);
      }
      throw ApiException(
        data['error']?.toString() ?? 'Failed to fetch profile',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 07: Modify user profile (name, password, address, lat/lng)
  Future<User> updateProfile({
    required String token,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    String? currentPassword,
    String? newPassword,
  }) async {
    if (_config.useMockMode) {
      final idx = _mockUsers.indexWhere((u) => u.token == token);
      if (idx == -1) throw ApiException('Unauthorized', 401);
      final updated = _mockUsers[idx].copyWith(
        name: name ?? _mockUsers[idx].name,
        address: address ?? _mockUsers[idx].address,
        latitude: latitude ?? _mockUsers[idx].latitude,
        longitude: longitude ?? _mockUsers[idx].longitude,
      );
      _mockUsers[idx] = updated;
      return updated;
    }

    try {
      final payload = <String, dynamic>{};
      if (name != null) payload['name'] = name.trim();
      if (address != null) payload['address'] = address.trim();
      if (latitude != null) payload['latitude'] = latitude;
      if (longitude != null) payload['longitude'] = longitude;
      if (newPassword != null && newPassword.isNotEmpty) {
        payload['current_password'] = currentPassword ?? '';
        payload['new_password'] = newPassword;
      }

      final response = await http
          .patch(
            Uri.parse('${_config.baseUrl}/api/profile'),
            headers: _buildHeaders(token: token),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return User.fromJson(data);
      }
      throw ApiException(
        data['error']?.toString() ?? 'Could not update profile',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 07: Upload profile picture via multipart/form-data
  Future<User> uploadAvatar({
    required String token,
    required List<int> bytes,
    required String filename,
  }) async {
    if (_config.useMockMode) {
      final idx = _mockUsers.indexWhere((u) => u.token == token);
      if (idx == -1) throw ApiException('Unauthorized', 401);
      return _mockUsers[idx];
    }

    try {
      final uri = Uri.parse('${_config.baseUrl}/api/profile/avatar');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(
          http.MultipartFile.fromBytes('avatar', bytes, filename: filename),
        );

      final streamed = await request.send().timeout(const Duration(seconds: 15));
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body);
      if (streamed.statusCode == 200) {
        return User.fromJson(data);
      }
      throw ApiException(
        data['error']?.toString() ?? 'Failed to upload avatar',
        streamed.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 07: Delete user profile picture
  Future<User> deleteAvatar({required String token}) async {
    if (_config.useMockMode) {
      final idx = _mockUsers.indexWhere((u) => u.token == token);
      if (idx == -1) throw ApiException('Unauthorized', 401);
      final updated = _mockUsers[idx].copyWith(clearAvatar: true);
      _mockUsers[idx] = updated;
      return updated;
    }

    try {
      final response = await http
          .delete(
            Uri.parse('${_config.baseUrl}/api/profile/avatar'),
            headers: _buildHeaders(token: token),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return User.fromJson(data);
      }
      throw ApiException(
        data['error']?.toString() ?? 'Failed to remove avatar',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 08: Retrieve user sessions for token management UI
  Future<List<Map<String, dynamic>>> getSessions({required String token}) async {
    if (_config.useMockMode) {
      return [
        {
          'id': 1,
          'token_preview': 'mock_tok...01',
          'device_info': 'Mock Mode Device',
          'ip_address': '127.0.0.1',
          'is_active': true,
          'is_current': true,
          'created_at': DateTime.now().toIso8601String(),
          'expires_at': DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
        },
      ];
    }

    try {
      final response = await http
          .get(
            Uri.parse('${_config.baseUrl}/api/sessions'),
            headers: _buildHeaders(token: token),
          )
          .timeout(const Duration(seconds: 8));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return (data as List).cast<Map<String, dynamic>>();
      }
      throw ApiException(
        data['error']?.toString() ?? 'Failed to load sessions',
        response.statusCode,
      );
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }

  /// Exercise 08: Revoke a specific session token
  Future<void> revokeSession({
    required String token,
    required int sessionId,
  }) async {
    if (_config.useMockMode) return;
    try {
      final response = await http
          .delete(
            Uri.parse('${_config.baseUrl}/api/sessions/$sessionId'),
            headers: _buildHeaders(token: token),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        throw ApiException(
          data['error']?.toString() ?? 'Failed to revoke session',
          response.statusCode,
        );
      }
    } on SocketException {
      throw ApiException('Cannot connect to REST API at ${_config.baseUrl}.');
    } on http.ClientException catch (e) {
      throw ApiException('Network connection error: ${e.message}');
    }
  }
}
