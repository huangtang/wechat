import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/call_service.dart';
import '../theme.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _initRenderers();
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  String _phaseLabel(CallPhase phase, bool isVideo) {
    switch (phase) {
      case CallPhase.outgoing:
        return '正在呼叫...';
      case CallPhase.incoming:
        return isVideo ? '邀请你视频通话' : '邀请你语音通话';
      case CallPhase.connecting:
        return '正在接通...';
      case CallPhase.connected:
        return isVideo ? '视频通话中' : '语音通话中';
      case CallPhase.idle:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final call = state.calls.active;
    if (call == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    if (_ready) {
      _localRenderer.srcObject = state.calls.localStream;
      _remoteRenderer.srcObject = state.calls.remoteStream;
    }

    final isVideo = call.media == CallMedia.video;
    final showRemote = call.phase == CallPhase.connected && isVideo;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: Stack(
          children: [
            if (showRemote && _ready)
              Positioned.fill(
                child: RTCVideoView(
                  _remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              )
            else
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: WeChatColors.brand,
                      child: Text(
                        call.peerName.isNotEmpty ? call.peerName.characters.first : '?',
                        style: const TextStyle(fontSize: 36, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      call.peerName,
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _phaseLabel(call.phase, isVideo),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            if (isVideo && _ready && state.calls.localStream != null)
              Positioned(
                right: 16,
                top: 16,
                width: 110,
                height: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: RTCVideoView(
                    _localRenderer,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 36,
              child: _buildControls(state, call),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls(AppState state, ActiveCall call) {
    if (call.phase == CallPhase.incoming) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _roundBtn(Icons.call_end, WeChatColors.danger, () => state.rejectCall()),
          _roundBtn(Icons.call, WeChatColors.brand, () => state.acceptCall()),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _roundBtn(
          state.calls.micMuted ? Icons.mic_off : Icons.mic,
          Colors.white24,
          () async {
            await state.calls.toggleMute();
            setState(() {});
          },
        ),
        _roundBtn(Icons.call_end, WeChatColors.danger, () async {
          await state.hangupCall();
          if (mounted) Navigator.of(context).maybePop();
        }),
        if (call.media == CallMedia.video)
          _roundBtn(
            state.calls.cameraOff ? Icons.videocam_off : Icons.videocam,
            Colors.white24,
            () async {
              await state.calls.toggleCamera();
              setState(() {});
            },
          )
        else
          _roundBtn(Icons.volume_up, Colors.white24, () {}),
      ],
    );
  }

  Widget _roundBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }
}
