import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import 'bookshelf_screen.dart';
import 'home_shell.dart';
import 'login_screen.dart';

/// Outer shell: always looks like an ebook app; chat is behind the cover.
class CoverShell extends StatefulWidget {
  const CoverShell({super.key});

  @override
  State<CoverShell> createState() => _CoverShellState();
}

class _CoverShellState extends State<CoverShell> with WidgetsBindingObserver {
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<AppState>();
    state.onCoverLockRequested = _lockToReader;
    _armIdleTimer();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _armIdleTimer() {
    _idleTimer?.cancel();
    final state = context.read<AppState>();
    if (!state.chatUnlocked) return;
    _idleTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted) return;
      context.read<AppState>().lockChatCover();
    });
  }

  void _onUserActivity() {
    final state = context.read<AppState>();
    if (state.chatUnlocked) {
      _armIdleTimer();
    }
  }

  void _lockToReader() {
    if (!mounted) return;
    context.read<AppState>().lockChatCover();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final app = context.read<AppState>();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      // Lock screen / background => return to ebook UI.
      app.lockChatCover();
      app.onEnterBackground();
    } else if (state == AppLifecycleState.resumed) {
      app.onEnterForeground();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    Widget body;
    if (!state.chatUnlocked) {
      body = const BookshelfScreen();
    } else if (state.me == null || state.token == null) {
      body = const LoginScreen(embeddedInCover: true);
    } else {
      body = const HomeShell();
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onUserActivity(),
      onPointerMove: (_) => _onUserActivity(),
      child: body,
    );
  }
}
