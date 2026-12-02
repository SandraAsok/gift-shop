import 'package:flutter/material.dart';
import 'api.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  const ProductDetailScreen({super.key, required this.product});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int quantity = 1;
  bool loading = false;

  Future<void> add() async {
    setState(() => loading = true);
    String message = 'Added to cart';
    try {
      await Api.addToCart(widget.product['id'], quantity);
    } catch (e) {
      message = '$e';
    }
    if (!mounted) return;
    setState(() => loading = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final stock = p['stock'] as int;
    return Scaffold(
      appBar: AppBar(title: Text(p['name'])),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '₹${p['price']}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(p['description']),
          const SizedBox(height: 12),
          Text(
            p['customizable'] == true
                ? 'Can be personalised'
                : 'Not customisable',
          ),
          Text(stock > 0 ? '$stock in stock' : 'Out of stock'),
          const SizedBox(height: 24),
          Row(
            children: [
              IconButton(
                onPressed: quantity > 1
                    ? () => setState(() => quantity--)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Text('$quantity'),
              IconButton(
                onPressed: quantity < stock
                    ? () => setState(() => quantity++)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: loading || stock == 0 ? null : add,
            child: Text(loading ? 'Please wait...' : 'Add to cart'),
          ),
        ],
      ),
    );
  }
}
