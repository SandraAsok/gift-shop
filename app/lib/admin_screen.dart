import 'package:flutter/material.dart';
import 'admin_order_screen.dart';
import 'api.dart';
import 'orders_screen.dart' show formatDate;
import 'product_form_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Products'),
              Tab(text: 'Orders'),
            ],
          ),
        ),
        body: const TabBarView(children: [_AdminProducts(), _AdminOrders()]),
      ),
    );
  }
}

class _AdminProducts extends StatefulWidget {
  const _AdminProducts();
  @override
  State<_AdminProducts> createState() => _AdminProductsState();
}

class _AdminProductsState extends State<_AdminProducts> {
  late Future<List<dynamic>> future = Api.products();

  Future<void> reload() async {
    setState(() => future = Api.products());
    await future.catchError((_) => <dynamic>[]);
  }

  Future<void> openForm([Map<String, dynamic>? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (saved == true) reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add gift'),
      ),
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
          final items = snap.data!;
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final p = items[i];
                return ListTile(
                  title: Text(p['name']),
                  subtitle: Text(
                    '₹${p['price']} · stock ${p['stock']} · ${p['category']}',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => openForm(p),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AdminOrders extends StatefulWidget {
  const _AdminOrders();
  @override
  State<_AdminOrders> createState() => _AdminOrdersState();
}

class _AdminOrdersState extends State<_AdminOrders> {
  late Future<List<dynamic>> future = Api.adminOrders();

  Future<void> reload() async {
    setState(() => future = Api.products());
    setState(() => future = Api.adminOrders());
    await future.catchError((_) => <dynamic>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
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
                  itemCount: orders.length,
                  itemBuilder: (context, i) {
                    final o = orders[i];
                    return ListTile(
                      title: Text('#${o['order_id']} · ${o['customer']}'),
                      subtitle: Text(formatDate('${o['created_at']}')),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('₹${o['total']}'),
                          Text(
                            '${o['status']}'.toUpperCase(),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                AdminOrderScreen(orderId: o['order_id']),
                          ),
                        );
                        reload();
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}
