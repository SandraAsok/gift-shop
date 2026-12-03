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
  final message = TextEditingController();

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> add() async {
    setState(() => loading = true);
    String text = 'Added to cart';
    try {
      await Api.addToCart(
        widget.product['id'],
        quantity,
        message: message.text.trim(),
      );
    } catch (e) {
      text = '$e';
    }
    if (!mounted) return;
    setState(() => loading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final stock = p['stock'] as int;
    final customizable = p['customizable'] == true;
    final url = p['image_url'] as String?;
    return Scaffold(
      appBar: AppBar(title: Text(p['name'])),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (url != null && url.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                height: 220,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => const SizedBox(),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            '₹${p['price']}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(p['description']),
          const SizedBox(height: 12),
          Text(stock > 0 ? '$stock in stock' : 'Out of stock'),
          if (customizable) ...[
            const SizedBox(height: 16),
            TextField(
              controller: message,
              maxLength: 200,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Personal message or name (optional)',
              ),
            ),
          ],
          const SizedBox(height: 12),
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
