import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tp3/main.dart';
import 'package:tp3/models/product.dart';
import 'package:tp3/providers/settings_provider.dart';
import 'package:tp3/screens/client/product_details_screen.dart';
import 'package:tp3/screens/settings/settings_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('PharmaStore opens the sign-in screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PharmaStoreApp()));

    expect(find.text('PharmaStore'), findsOneWidget);
    expect(
      find.text('Sign in to access your pharmaceutical portal'),
      findsOneWidget,
    );
  });

  testWidgets('ProductDetailsScreen displays details and adds item to cart', (
    tester,
  ) async {
    const product = Product(
      id: 1,
      name: 'Paracetamol 500mg',
      description: 'Fever and pain relief',
      price: 220.0,
      quantity: 10,
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ProductDetailsScreen(product: product)),
      ),
    );

    expect(find.text('Paracetamol 500mg'), findsOneWidget);
    expect(find.text('Fever and pain relief'), findsOneWidget);
    expect(find.text('10 units'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.tap(find.textContaining('Add to Cart'));
    await tester.pump();

    expect(find.textContaining('Added 2 × Paracetamol 500mg'), findsOneWidget);
  });

  testWidgets('SettingsScreen switches language and dark mode', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    // Switch dark mode on
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(container.read(settingsProvider).isDarkMode, isTrue);

    // Switch language to French
    await tester.tap(find.text('Français'));
    await tester.pump();
    expect(container.read(settingsProvider).languageCode, 'fr');
    expect(find.text('Paramètres'), findsOneWidget);
  });
}
