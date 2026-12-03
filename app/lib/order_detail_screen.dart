import 'package:flutter/material.dart';
import 'api.dart';
import 'orders_screen.dart' show formatDate;

class OrderDetailScreen extends StatelessWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #$orderId')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: Api.orderDetail(orderId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('${snap.error}'));
          }
          final o = snap.data!;
          final items = o['items'] as List<dynamic>;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Status: ${'${o['status']}'.toUpperCase()}',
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
                  title: Text(i['name']),
                  subtitle: Text(
                    'Qty ${i['quantity']} · ₹${i['price']}'
                    '${i['custom_message'] != null ? '\nMessage: ${i['custom_message']}' : ''}',
                  ),
                  isThreeLine: i['custom_message'] != null,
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
            ],
          );
        },
      ),
    );
  }
}
