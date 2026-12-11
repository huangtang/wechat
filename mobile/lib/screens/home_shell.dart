import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import 'call_screen.dart';
import 'chat_list_screen.dart';
import 'contacts_screen.dart';
import 'me_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _callRouteOpen = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    state.onIncomingCall = _ensureCallScreen;
    state.onCallUpdated = _ensureCallScreen;
  }

  void _ensureCallScreen() {
    if (!mounted) return;
    final call = context.read<AppState>().calls.active;
    if (call == null) {
      if (_callRouteOpen) {
        Navigator.of(context, rootNavigator: true).pop();
        _callRouteOpen = false;
      }
      return;
    }
    if (_callRouteOpen) return;
    _callRouteOpen = true;
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const CallScreen()))
        .whenComplete(() {
      _callRouteOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      ChatListScreen(),
      ContactsScreen(),
      MeScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: WeChatColors.navBar,
        indicatorColor: WeChatColors.brand.withOpacity(0.15),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: '微信',
          ),
          NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts),
            label: '通讯录',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '我',
          ),
        ],
      ),
    );
  }
}
