import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/cover_shell.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  runApp(const MicroChatApp());
}

class MicroChatApp extends StatelessWidget {
  const MicroChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..bootstrap(),
      child: MaterialApp(
        title: '静读',
        debugShowCheckedModeBanner: false,
        theme: buildWeChatTheme(),
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.bootstrapping) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F1E7),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    // Always enter ebook cover first; chat is unlocked via reader gesture.
    return const CoverShell();
  }
}
