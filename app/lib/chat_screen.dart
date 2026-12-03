import 'package:flutter/material.dart';
import 'api.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final message = TextEditingController();
  final budget = TextEditingController();
  final scroll = ScrollController();
  final List<Map<String, dynamic>> chat = [];
  bool loading = false;

  @override
  void dispose() {
    message.dispose();
    budget.dispose();
    scroll.dispose();
    super.dispose();
  }

  List<Map<String, String>> recentTurns() {
    final ok = chat.where((m) => m['error'] != true).toList();
    final recent = ok.length > 8 ? ok.sublist(ok.length - 8) : ok;
    return [
      for (final m in recent)
        {
          'role': m['role'] as String,
          'text': '${m['text']}'.length > 1000
              ? '${m['text']}'.substring(0, 1000)
              : '${m['text']}',
        },
    ];
  }

  Future<void> send() async {
    final text = message.text.trim();
    if (text.length < 3 || loading) return;
    final max = double.tryParse(budget.text.trim());
    final history = recentTurns(); // before adding the new message
    setState(() {
      chat.add({'role': 'user', 'text': text});
      loading = true;
    });
    message.clear();
    try {
      final r = await Api.chat(text, max, history);
      chat.add({
        'role': 'ai',
        'text': r['reply'],
        'products': r['products'] ?? [],
      });
    } catch (e) {
      chat.add({'role': 'ai', 'text': '$e', 'products': [], 'error': true});
    }
    if (!mounted) return;
    setState(() => loading = false);
    await Future.delayed(const Duration(milliseconds: 100));
    if (scroll.hasClients) {
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> addOne(Map<String, dynamic> p) async {
    String msg = '${p['name']} added to cart';
    try {
      await Api.addToCart(p['id'], 1);
    } catch (e) {
      msg = '$e';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gift Helper'),
        actions: [
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.refresh),
            onPressed: loading ? null : () => setState(chat.clear),
          ),
          IconButton(
            tooltip: 'Cart',
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CartScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: chat.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Tell me who the gift is for, the occasion and your budget.',
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: chat.length,
                    itemBuilder: (context, i) {
                      final m = chat[i];
                      final isUser = m['role'] == 'user';
                      final products = (m['products'] ?? []) as List<dynamic>;
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Card(
                            color: isUser
                                ? Theme.of(context).colorScheme.primaryContainer
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${m['text']}'),
                                  for (final p in products)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(p['name']),
                                      subtitle: Text(
                                        '₹${p['price']}${p['customizable'] == true ? ' · personalisable' : ''}',
                                      ),
                                      trailing: TextButton(
                                        onPressed: () => addOne(p),
                                        child: const Text('Add'),
                                      ),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ProductDetailScreen(product: p),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (loading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: budget,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Max budget in ₹ (optional)',
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: message,
                        onSubmitted: (_) => send(),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Birthday gift for my friend',
                        ),
                      ),
                    ),
                    IconButton(onPressed: send, icon: const Icon(Icons.send)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
