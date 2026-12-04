import 'package:convex_bottom_bar/convex_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'cart_screen.dart';
import 'chat_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  int cartKey = 0; // changing it reloads the cart each time you open the tab

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          const HomeScreen(),
          const ChatScreen(),
          CartScreen(key: ValueKey(cartKey)),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: ConvexAppBar(
        style: TabStyle.flip,
        backgroundColor: scheme.primary,
        color: Colors.white70,
        activeColor: Colors.white,
        initialActiveIndex: index,
        items: [
          TabItem(icon: Icons.home_rounded, title: 'Home'),
          TabItem(icon: Icons.auto_awesome, title: 'Gift helper'),
          TabItem(icon: Icons.shopping_bag_rounded, title: 'Cart'),
          TabItem(icon: Icons.person_rounded, title: 'Profile'),
        ],
        onTap: (i) => setState(() {
          if (i == 2) cartKey++;
          index = i;
        }),
      ),
    );
  }
}
