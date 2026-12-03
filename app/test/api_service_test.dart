import 'package:flutter_test/flutter_test.dart';
import 'package:tp3/services/api_config.dart';
import 'package:tp3/services/api_service.dart';

void main() {
  final api = ApiService();

  setUp(() => ApiConfig().setMockMode(true));
  tearDown(() => ApiConfig().setMockMode(false));

  test('mock client can place an order and read it from history', () async {
    final client = await api.login(
      email: 'client@pharmastore.dz',
      password: 'password123',
    );

    final order = await api.placeOrder(
      token: client.token,
      deliveryAddress: 'Constantine 2 University',
      items: const [
        {'product': 1, 'quantity': 2},
      ],
    );

    expect(order['total_price'], 440);
    expect(order['delivery_address'], 'Constantine 2 University');
    expect(
      (order['items'] as List).single['product_name'],
      'Paracetamol 500mg',
    );
    final history = await api.getOrders(token: client.token);
    expect(history, hasLength(1));
    expect(history.single['id'], order['id']);
  });

  test('mock pharmacist CRUD and client profile update work', () async {
    final pharmacist = await api.login(
      email: 'pharmacist@pharmastore.dz',
      password: 'password123',
    );

    final created = await api.addProduct(
      token: pharmacist.token,
      name: 'Zinc 15mg',
      description: 'Immune support',
      price: 450,
      quantity: 30,
    );
    expect(created.name, 'Zinc 15mg');

    final searchResults = await api.getProducts(
      token: pharmacist.token,
      search: 'Zinc',
      limit: 20,
    );
    expect(searchResults.any((p) => p.id == created.id), isTrue);

    final updatedUser = await api.updateProfile(
      token: pharmacist.token,
      name: 'Dr. Amina Updated',
      address: 'Ali Mendjeli',
      latitude: 36.2461,
      longitude: 6.5701,
    );
    expect(updatedUser.name, 'Dr. Amina Updated');
    expect(updatedUser.latitude, 36.2461);

    final sessions = await api.getSessions(token: pharmacist.token);
    expect(sessions, isNotEmpty);

    await api.deleteProduct(id: created.id, token: pharmacist.token);
  });
}
