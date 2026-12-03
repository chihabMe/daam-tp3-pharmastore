import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/product_provider.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool _submitting = false;
  Future<void> _checkout() async {
    final cart = ref.read(cartProvider);
    final user = ref.read(authProvider).user;
    if (user == null || cart.quantities.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(apiServiceProvider)
          .placeOrder(
            token: user.token,
            deliveryAddress: user.address,
            items: cart.quantities.entries
                .map((entry) => {'product': entry.key, 'quantity': entry.value})
                .toList(),
          );
      ref.read(cartProvider.notifier).clear();
      await ref.read(productListProvider.notifier).fetchProducts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order placed successfully')),
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Your cart')),
      body: cart.quantities.isEmpty
          ? const Center(child: Text('Your cart is empty.'))
          : ListView(
              children: [
                for (final entry in cart.quantities.entries)
                  ListTile(
                    title: Text(cart.products[entry.key]!.name),
                    subtitle: Text(
                      '${cart.products[entry.key]!.formattedPrice} each',
                    ),
                    leading: IconButton(
                      onPressed: () =>
                          ref.read(cartProvider.notifier).remove(entry.key),
                      icon: const Icon(Icons.delete_outline),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => ref
                              .read(cartProvider.notifier)
                              .decrement(entry.key),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('${entry.value}'),
                        IconButton(
                          onPressed: () => ref
                              .read(cartProvider.notifier)
                              .add(cart.products[entry.key]!),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${cart.total.toStringAsFixed(2)} DZD',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submitting || cart.quantities.isEmpty
                      ? null
                      : _checkout,
                  child: Text(_submitting ? 'Placing order…' : 'Place order'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
