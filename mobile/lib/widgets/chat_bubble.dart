import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/message.dart';
import '../screens/video_player_screen.dart';
import '../theme.dart';

class ChatBubble extends StatefulWidget {
  final ChatMessage message;
  final bool isSelf;
  final String Function(String) resolveUrl;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isSelf,
    required this.resolveUrl,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
      return;
    }
    final url = widget.resolveUrl(widget.message.content);
    await _player.play(UrlSource(url));
    setState(() => _playing = true);
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  void _openVideo() {
    final url = widget.resolveUrl(widget.message.content);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(url: url)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.isSelf ? WeChatColors.bubbleSelf : WeChatColors.bubblePeer;
    final align = widget.isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
      bottomLeft: Radius.circular(widget.isSelf ? 8 : 2),
      bottomRight: Radius.circular(widget.isSelf ? 2 : 8),
    );

    final isMedia = widget.message.type == MessageType.image ||
        widget.message.type == MessageType.video;

    Widget child;
    switch (widget.message.type) {
      case MessageType.text:
        child = Text(
          widget.message.content,
          style: const TextStyle(fontSize: 16, height: 1.35, color: WeChatColors.textPrimary),
        );
        break;
      case MessageType.image:
        child = ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: CachedNetworkImage(
            imageUrl: widget.resolveUrl(widget.message.content),
            width: 180,
            fit: BoxFit.cover,
            placeholder: (_, __) => const SizedBox(
              width: 120,
              height: 120,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            errorWidget: (_, __, ___) => const Icon(Icons.broken_image),
          ),
        );
        break;
      case MessageType.video:
        final secs = widget.message.durationMs == null
            ? null
            : ((widget.message.durationMs!) / 1000).ceil();
        child = InkWell(
          onTap: _openVideo,
          child: Container(
            width: 180,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.play_circle_fill, color: Colors.white, size: 48),
                Positioned(
                  left: 8,
                  bottom: 6,
                  child: Text(
                    secs == null ? '视频' : '视频 $secs"',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
        break;
      case MessageType.voice:
        final secs = ((widget.message.durationMs ?? 1000) / 1000).ceil();
        child = InkWell(
          onTap: _toggleVoice,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_playing ? Icons.stop_circle_outlined : Icons.play_arrow_rounded,
                  color: WeChatColors.textPrimary),
              const SizedBox(width: 6),
              Text('$secs"', style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 18),
              Icon(Icons.graphic_eq, size: 18, color: WeChatColors.textSecondary.withOpacity(0.8)),
            ],
          ),
        );
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            padding: isMedia
                ? const EdgeInsets.all(3)
                : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: bg, borderRadius: radius),
            child: child,
          ),
        ],
      ),
    );
  }
}
