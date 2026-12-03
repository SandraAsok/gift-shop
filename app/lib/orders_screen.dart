import 'package:flutter/material.dart';
import 'api.dart';
import 'order_detail_screen.dart';

String formatDate(String iso) =>
    iso.length >= 16 ? '${iso.substring(0, 10)} ${iso.substring(11, 16)}' : iso;

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<dynamic>> future = Api.orders();

  Future<void> reload() async {
    setState(() => future = Api.products());
    setState(() => future = Api.orders());
    await future.catchError((_) => <dynamic>[]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: FutureBuilder<List<dynamic>>(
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
          final orders = snap.data!;
          return RefreshIndicator(
            onRefresh: reload,
            child: orders.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text('No orders yet')),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    itemBuilder: (context, i) {
                      final o = orders[i];
                      return Card(
                        child: ListTile(
                          title: Text('Order #${o['order_id']}'),
                          subtitle: Text(formatDate('${o['created_at']}')),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₹${o['total']}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${o['status']}'.toUpperCase(),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  OrderDetailScreen(orderId: o['order_id']),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
