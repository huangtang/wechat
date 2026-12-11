import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/message.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  String _preview(ChatMessage m) {
    switch (m.type) {
      case MessageType.image:
        return '[图片]';
      case MessageType.voice:
        return '[语音]';
      case MessageType.video:
        return '[视频]';
      case MessageType.text:
        return m.content;
    }
  }

  String _time(DateTime dt) {
    final now = DateTime.now();
    if (now.difference(dt).inDays == 0) {
      return DateFormat('HH:mm').format(dt);
    }
    return DateFormat('MM/dd').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('微聊'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () => state.refreshHome(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state.conversations.isEmpty
          ? const Center(
              child: Text(
                '暂无会话\n去通讯录找人聊聊',
                textAlign: TextAlign.center,
                style: TextStyle(color: WeChatColors.textSecondary),
              ),
            )
          : RefreshIndicator(
              onRefresh: state.refreshHome,
              child: ListView.separated(
                itemCount: state.conversations.length,
                separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                itemBuilder: (context, index) {
                  final item = state.conversations[index];
                  final online = state.onlineIds.contains(item.peer.id);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: UserAvatar(name: item.peer.displayName, online: online),
                    title: Text(
                      item.peer.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    subtitle: Text(
                      _preview(item.lastMessage),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: WeChatColors.textSecondary),
                    ),
                    trailing: Text(
                      _time(item.lastMessage.createdAt),
                      style: const TextStyle(fontSize: 12, color: WeChatColors.textSecondary),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(peer: item.peer),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}
