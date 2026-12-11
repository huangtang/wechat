import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final bool embeddedInCover;

  const LoginScreen({super.key, this.embeddedInCover = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  late final TextEditingController _server;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _server = TextEditingController(text: state.serverUrl);
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      await state.saveServerUrl(_server.text);
      await state.login(
        username: _username.text.trim(),
        password: _password.text,
      );
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: WeChatColors.brand,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.chat_bubble, color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                '账号登录',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: WeChatColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                '登录后可使用消息功能',
                style: TextStyle(color: WeChatColors.textSecondary),
              ),
            ),
            const SizedBox(height: 36),
            TextField(
              controller: _username,
              decoration: const InputDecoration(hintText: '用户名'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              decoration: const InputDecoration(hintText: '密码'),
              obscureText: true,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _server,
              decoration: const InputDecoration(
                hintText: '服务器地址',
                helperText: '例如 http://110.40.155.43:3080',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: WeChatColors.danger)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('登录'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                );
              },
              child: const Text('注册账号'),
            ),
            const SizedBox(height: 12),
            const Text(
              '演示账号：alice / bob / carol，密码均为 1234',
              textAlign: TextAlign.center,
              style: TextStyle(color: WeChatColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
