import 'package:app/admin_screen.dart';
import 'package:app/orders_screen.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'cart_screen.dart';
import 'chat_screen.dart';
import 'main.dart';
import 'product_card.dart';
import 'product_detail_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late Future<List<dynamic>> future = Api.products();
  String query = '';
  String? category;

  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    Api.isAdmin().then((v) {
      if (mounted) setState(() => isAdmin = v);
    });
  }

  Future<void> reload() async {
    setState(() => future = Api.products());
    await future.catchError((_) => <dynamic>[]);
  }

  List<dynamic> filtered(List<dynamic> all) {
    final q = query.toLowerCase();
    return all.where((p) {
      final okCategory = category == null || p['category'] == category;
      final okQuery =
          q.isEmpty ||
          '${p['name']} ${p['description']}'.toLowerCase().contains(q);
      return okCategory && okQuery;
    }).toList();
  }

  void open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> logout() async {
    await Api.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gift Shop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => open(const OrdersScreen()),
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () async {
                await Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AdminScreen()));
                reload();
              },
            ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => open(const CartScreen()),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: logout),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => open(const ChatScreen()),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Gift helper'),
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
          final all = snap.data!;
          final categories =
              all.map((p) => p['category'] as String).toSet().toList()..sort();
          final items = filtered(all);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search gifts',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final c in [null, ...categories])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c ?? 'All'),
                          selected: category == c,
                          onSelected: (_) => setState(() => category = c),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: reload,
                  child: items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('No gifts found')),
                          ],
                        )
                      : GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                childAspectRatio: 0.72,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                              ),
                          itemCount: items.length,
                          itemBuilder: (context, i) => ProductCard(
                            product: items[i],
                            onTap: () =>
                                open(ProductDetailScreen(product: items[i])),
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
