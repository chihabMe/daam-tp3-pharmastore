import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tp3/services/api_config.dart';
import 'package:tp3/services/api_service.dart';
import 'package:tp3/services/ssl_http_helper.dart';

void main() {
  test('Flutter ApiService talks to live Django HTTPS (8443) + PostgreSQL', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Reset test HttpOverrides and load the generated SSL cert (Exercise 08)
    HttpOverrides.global = null;
    await configureSslCertificate();

    final config = ApiConfig();
    config.setMockMode(false);
    config.setBaseUrl('https://127.0.0.1:8443');

    final api = ApiService();

    // 1. Health check over HTTPS
    final healthy = await api.checkHealth();
    expect(healthy, isTrue);

    // 2. Ex 01 Login Pharmacist & Client
    final pharm = await api.login(
      email: 'pharmacist@pharmastore.dz',
      password: 'password123',
    );
    expect(pharm.isPharmacist, isTrue);
    expect(pharm.token, isNotEmpty);

    final client = await api.login(
      email: 'client@pharmastore.dz',
      password: 'password123',
    );
    expect(client.isClient, isTrue);

    // 3. Ex 02 Pharmacist CRUD
    final added = await api.addProduct(
      name: 'FlutterLiveTest 100mg',
      description: 'Created from Flutter HTTPS integration test',
      price: 500.0,
      quantity: 15,
      token: pharm.token,
    );
    expect(added.name, 'FlutterLiveTest 100mg');

    final updated = await api.updateProduct(
      id: added.id,
      name: 'FlutterLiveTest 200mg',
      description: 'Updated over HTTPS',
      price: 550.0,
      quantity: 20,
      token: pharm.token,
    );
    expect(updated.price, 550.0);

    // 4. Ex 03 & Ex 08 Search with row limit
    final found = await api.getProducts(search: 'FlutterLiveTest', limit: 20);
    expect(found.any((p) => p.id == added.id), isTrue);

    // 5. Ex 04 & Ex 05 Order checkout & order history
    final order = await api.placeOrder(
      token: client.token,
      deliveryAddress: 'Constantine 2 University',
      items: [
        {'product': added.id, 'quantity': 2},
      ],
    );
    expect(order['total_price'], 1100.0);

    final history = await api.getOrders(token: client.token);
    expect(history.any((o) => o['id'] == order['id']), isTrue);

    // Clean up test product
    final deleted = await api.deleteProduct(id: added.id, token: pharm.token);
    expect(deleted, isTrue);

    // 6. Ex 07 Profile update + Avatar upload
    final profile = await api.updateProfile(
      token: client.token,
      address: 'Ali Mendjeli, Constantine',
      latitude: 36.2461,
      longitude: 6.5701,
    );
    expect(profile.latitude, 36.2461);

    // Minimal valid 1x1 PNG
    final pngBytes = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
      0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
      0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
      0x00, 0x03, 0x01, 0x01, 0x00, 0x18, 0xDD, 0x8D,
      0xB0, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
      0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);
    final withAvatar = await api.uploadAvatar(
      token: client.token,
      bytes: pngBytes,
      filename: 'test_avatar.png',
    );
    expect(withAvatar.avatarUrl, isNotNull);
    await api.deleteAvatar(token: client.token);

    // 7. Ex 08 Sessions & Logout
    final sessions = await api.getSessions(token: client.token);
    expect(sessions, isNotEmpty);

    await api.logout(token: client.token);
    await api.logout(token: pharm.token);
  });
}
