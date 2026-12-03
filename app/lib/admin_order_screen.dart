import 'package:flutter/material.dart';
import 'api.dart';
import 'orders_screen.dart' show formatDate;

const orderStatuses = [
  'pending',
  'confirmed',
  'packed',
  'shipped',
  'delivered',
  'cancelled',
];

class AdminOrderScreen extends StatefulWidget {
  final int orderId;
  const AdminOrderScreen({super.key, required this.orderId});
  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  late Future<Map<String, dynamic>> future = Api.adminOrder(widget.orderId);
  String? status;
  bool saving = false;

  Future<void> save() async {
    setState(() => saving = true);
    String msg = 'Status updated';
    try {
      await Api.setOrderStatus(widget.orderId, status!);
    } catch (e) {
      msg = '$e';
    }
    if (!mounted) return;
    setState(() {
      saving = false;
      status = null;
      future = Api.adminOrder(widget.orderId);
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          final o = snap.data!;
          final items = o['items'] as List<dynamic>;
          final current = o['status'] as String;
          final locked = current == 'cancelled';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${o['customer']} · ${o['email']}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('Placed: ${formatDate('${o['created_at']}')}'),
              const SizedBox(height: 8),
              Text(
                'Delivery address',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              Text('${o['address']}'),
              const Divider(height: 32),
              for (final i in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  isThreeLine: i['custom_message'] != null,
                  title: Text(i['name']),
                  subtitle: Text(
                    'Qty ${i['quantity']} · ₹${i['price']}'
                    '${i['custom_message'] != null ? '\nMessage: ${i['custom_message']}' : ''}',
                  ),
                  trailing: Text('₹${i['subtotal']}'),
                ),
              if (o['gift_wrap'] == true)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gift wrap'),
                  trailing: Text('₹${o['gift_wrap_fee']}'),
                ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Total',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                trailing: Text(
                  '₹${o['total']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButton<String>(
                isExpanded: true,
                value: status ?? current,
                items: [
                  for (final s in orderStatuses)
                    DropdownMenuItem(value: s, child: Text(s.toUpperCase())),
                ],
                onChanged: locked ? null : (v) => setState(() => status = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    (saving || locked || status == null || status == current)
                    ? null
                    : save,
                child: Text(saving ? 'Saving...' : 'Update status'),
              ),
              if (locked)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Cancelled orders can\'t be changed.'),
                ),
            ],
          );
        },
      ),
    );
  }
}
