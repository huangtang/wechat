import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../models/user.dart';
import '../providers/app_state.dart';
import '../services/call_service.dart';
import '../services/ephemeral_media.dart';
import '../theme.dart';
import '../widgets/chat_bubble.dart';

class ChatScreen extends StatefulWidget {
  final ChatUser peer;

  const ChatScreen({super.key, required this.peer});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  bool _voiceMode = false;
  bool _recording = false;
  bool _sendingMedia = false;
  DateTime? _recordStartedAt;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<AppState>().loadMessages(widget.peer.id, force: true);
      _jumpBottom();
    });
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _text.dispose();
    _scroll.dispose();
    _recorder.dispose();
    super.dispose();
  }

  void _jumpBottom() {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  Future<void> _sendText() async {
    final value = _text.text;
    if (value.trim().isEmpty) return;
    _text.clear();
    final state = context.read<AppState>();
    await state.sendText(widget.peer.id, value);
    if (!mounted) return;
    state.notifyTyping(widget.peer.id, false);
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpBottom());
  }

  Future<void> _showMediaSheet() async {
    if (_sendingMedia) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('拍照'),
              subtitle: const Text('拍摄后发送，不保存到相册'),
              onTap: () {
                Navigator.pop(ctx);
                _captureAndSendPhoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('拍视频'),
              subtitle: const Text('录制后发送，不保存到相册'),
              onTap: () {
                Navigator.pop(ctx);
                _captureAndSendVideo();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<bool> _ensureCameraPermission({required bool needMic}) async {
    final cam = await Permission.camera.request();
    if (!cam.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('需要相机权限')),
        );
      }
      return false;
    }
    if (needMic) {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('拍视频需要麦克风权限')),
          );
        }
        return false;
      }
    }
    return true;
  }

  Future<void> _captureAndSendPhoto() async {
    final state = context.read<AppState>();
    if (!await _ensureCameraPermission(needMic: false)) return;
    if (!mounted) return;
    setState(() => _sendingMedia = true);
    File? file;
    try {
      file = await EphemeralMedia.capturePhoto();
      if (file == null) return;
      await state.sendImage(widget.peer.id, file);
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _jumpBottom());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发送失败: $e')),
        );
      }
    } finally {
      // Always wipe local capture — never leave it in album/cache.
      await EphemeralMedia.deleteQuietly(file);
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  Future<void> _captureAndSendVideo() async {
    final state = context.read<AppState>();
    if (!await _ensureCameraPermission(needMic: true)) return;
    if (!mounted) return;
    setState(() => _sendingMedia = true);
    File? file;
    try {
      file = await EphemeralMedia.captureVideo();
      if (file == null) return;
      await state.sendVideo(widget.peer.id, file);
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _jumpBottom());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('发送失败: $e')),
        );
      }
    } finally {
      await EphemeralMedia.deleteQuietly(file);
      if (mounted) setState(() => _sendingMedia = false);
    }
  }

  Future<void> _startRecord() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('需要麦克风权限才能发送语音')),
        );
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    setState(() {
      _recording = true;
      _recordStartedAt = DateTime.now();
    });
  }

  Future<void> _stopRecord({required bool send}) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final path = await _recorder.stop();
    final started = _recordStartedAt;
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordStartedAt = null;
    });
    if (!send || path == null || started == null) {
      if (path != null) {
        await EphemeralMedia.deleteQuietly(File(path));
      }
      return;
    }
    final duration = DateTime.now().difference(started).inMilliseconds;
    if (duration < 400) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('说话时间太短')),
      );
      await EphemeralMedia.deleteQuietly(File(path));
      return;
    }
    final file = File(path);
    try {
      await state.sendVoice(widget.peer.id, file, duration);
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _jumpBottom());
      }
    } finally {
      await EphemeralMedia.deleteQuietly(file);
    }
  }

  Future<void> _startCall(CallMedia media) async {
    final state = context.read<AppState>();
    final granted = media == CallMedia.video
        ? await Permission.camera.request().isGranted &&
            await Permission.microphone.request().isGranted
        : await Permission.microphone.request().isGranted;
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请授予通话所需权限')),
        );
      }
      return;
    }
    await state.startCall(peer: widget.peer, media: media);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state.cachedMessages(widget.peer.id);
    final typing = state.typingPeers[widget.peer.id] == true;
    final meId = state.me?.id;

    return Scaffold(
      backgroundColor: WeChatColors.chatBg,
      appBar: AppBar(
        title: Column(
          children: [
            Text(widget.peer.displayName),
            if (typing)
              const Text(
                '对方正在输入...',
                style: TextStyle(fontSize: 11, color: WeChatColors.textSecondary),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '语音通话',
            onPressed: () => _startCall(CallMedia.audio),
            icon: const Icon(Icons.call),
          ),
          IconButton(
            tooltip: '视频通话',
            onPressed: () => _startCall(CallMedia.video),
            icon: const Icon(Icons.videocam),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_sendingMedia)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return ChatBubble(
                  message: msg,
                  isSelf: msg.fromId == meId,
                  resolveUrl: state.api.resolveUrl,
                );
              },
            ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return SafeArea(
      top: false,
      child: Container(
        color: const Color(0xFFF7F7F7),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _voiceMode = !_voiceMode),
              icon: Icon(_voiceMode ? Icons.keyboard_alt_outlined : Icons.keyboard_voice),
            ),
            Expanded(
              child: _voiceMode
                  ? GestureDetector(
                      onLongPressStart: (_) => _startRecord(),
                      onLongPressEnd: (_) => _stopRecord(send: true),
                      onLongPressCancel: () => _stopRecord(send: false),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: WeChatColors.divider),
                        ),
                        child: Text(
                          _recording ? '松开 结束' : '按住 说话',
                          style: TextStyle(
                            color: _recording ? WeChatColors.danger : WeChatColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: '输入消息',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (v) {
                        final state = context.read<AppState>();
                        state.notifyTyping(widget.peer.id, v.isNotEmpty);
                        _typingDebounce?.cancel();
                        _typingDebounce = Timer(const Duration(seconds: 2), () {
                          state.notifyTyping(widget.peer.id, false);
                        });
                      },
                      onSubmitted: (_) => _sendText(),
                    ),
            ),
            IconButton(
              onPressed: _sendingMedia ? null : _showMediaSheet,
              icon: const Icon(Icons.add_circle_outline),
              tooltip: '拍照 / 拍视频',
            ),
            if (!_voiceMode)
              IconButton(
                onPressed: _sendText,
                icon: const Icon(Icons.send, color: WeChatColors.brand),
              ),
          ],
        ),
      ),
    );
  }
}
