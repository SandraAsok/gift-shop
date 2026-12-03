import 'package:flutter/material.dart';
import 'api.dart';

class ProductFormScreen extends StatefulWidget {
  final Map<String, dynamic>? product;
  const ProductFormScreen({super.key, this.product});
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  late final nameC = TextEditingController(text: widget.product?['name']);
  late final descC = TextEditingController(
    text: widget.product?['description'],
  );
  late final priceC = TextEditingController(
    text: widget.product?['price']?.toString(),
  );
  late final stockC = TextEditingController(
    text: widget.product?['stock']?.toString(),
  );
  late final imageC = TextEditingController(text: widget.product?['image_url']);
  late final categoryC = TextEditingController(
    text: widget.product?['category'],
  );
  late final occasionC = TextEditingController(
    text: widget.product?['occasion'],
  );
  late final recipientC = TextEditingController(
    text: widget.product?['recipient'],
  );
  late bool customizable = widget.product?['customizable'] == true;
  bool saving = false;

  @override
  void dispose() {
    for (final c in [
      nameC,
      descC,
      priceC,
      stockC,
      imageC,
      categoryC,
      occasionC,
      recipientC,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void show(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> save() async {
    final price = double.tryParse(priceC.text.trim());
    final stock = int.tryParse(stockC.text.trim());
    final required = [nameC, descC, categoryC, occasionC, recipientC];
    if (required.any((c) => c.text.trim().isEmpty) ||
        price == null ||
        price <= 0 ||
        stock == null ||
        stock < 0) {
      show('Fill every field. Price must be above 0 and stock 0 or more.');
      return;
    }
    final image = imageC.text.trim();
    setState(() => saving = true);
    try {
      await Api.saveProduct({
        'name': nameC.text.trim(),
        'description': descC.text.trim(),
        'price': price,
        'stock': stock,
        'image_url': image.isEmpty ? null : image,
        'category': categoryC.text.trim().toLowerCase(),
        'occasion': occasionC.text.trim().toLowerCase(),
        'recipient': recipientC.text.trim().toLowerCase(),
        'customizable': customizable,
      }, id: widget.product?['id']);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      show('$e');
    }
  }

  Widget field(
    String label,
    TextEditingController c, {
    TextInputType? type,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      keyboardType: type,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'Add gift' : 'Edit gift'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          field('Name', nameC),
          field('Description', descC, lines: 3),
          field(
            'Price (₹)',
            priceC,
            type: const TextInputType.numberWithOptions(decimal: true),
          ),
          field('Stock', stockC, type: TextInputType.number),
          field('Image link (optional)', imageC, type: TextInputType.url),
          field('Category (e.g. mugs)', categoryC),
          field('Occasion (e.g. birthday)', occasionC),
          field('Recipient (e.g. friend)', recipientC),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Can be personalised'),
            value: customizable,
            onChanged: (v) => setState(() => customizable = v),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}
