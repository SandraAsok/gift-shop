import 'package:flutter/material.dart';
import 'api.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<Map<String, dynamic>> future = Api.cart();
  final address = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  void reload() => setState(() => future = Api.cart());

  void show(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> remove(int id) async {
    try {
      await Api.removeFromCart(id);
      reload();
    } catch (e) {
      if (mounted) show('$e');
    }
  }

  Future<void> checkout() async {
    setState(() => busy = true);
    try {
      final id = await Api.placeOrder(address.text.trim());
      address.clear();
      reload();
      if (mounted) show('Order #$id placed');
    } catch (e) {
      if (mounted) show('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}'),
                  TextButton(onPressed: reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final items = snap.data!['items'] as List<dynamic>;
          if (items.isEmpty) {
            return const Center(child: Text('Your cart is empty'));
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    for (final i in items)
                      ListTile(
                        title: Text(i['name']),
                        subtitle: Text('Qty ${i['quantity']} · ₹${i['price']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => remove(i['product_id']),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Total: ₹${snap.data!['total']}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    TextField(
                      controller: address,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Delivery address',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: busy ? null : checkout,
                        child: Text(busy ? 'Placing...' : 'Place order'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
