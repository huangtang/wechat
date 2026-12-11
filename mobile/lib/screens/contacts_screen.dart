import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'chat_screen.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final contacts = [...state.contacts]
      ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));

    return Scaffold(
      appBar: AppBar(title: Text('通讯录 (${contacts.length})')),
      body: contacts.isEmpty
          ? const Center(
              child: Text('还没有其他用户', style: TextStyle(color: WeChatColors.textSecondary)),
            )
          : RefreshIndicator(
              onRefresh: state.refreshHome,
              child: ListView.separated(
                itemCount: contacts.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                itemBuilder: (context, index) {
                  final user = contacts[index];
                  final online = state.onlineIds.contains(user.id);
                  return ListTile(
                    leading: UserAvatar(name: user.displayName, online: online),
                    title: Text(user.displayName),
                    subtitle: Text(
                      online ? '在线 · @${user.username}' : '@${user.username}',
                      style: TextStyle(
                        color: online ? WeChatColors.brand : WeChatColors.textSecondary,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ChatScreen(peer: user)),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}
