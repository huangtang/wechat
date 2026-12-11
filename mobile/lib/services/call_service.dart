import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'socket_service.dart';

enum CallMedia { audio, video }

enum CallPhase { idle, outgoing, incoming, connecting, connected }

class ActiveCall {
  final String callId;
  final int peerId;
  final String peerName;
  final CallMedia media;
  final bool isCaller;
  CallPhase phase;

  ActiveCall({
    required this.callId,
    required this.peerId,
    required this.peerName,
    required this.media,
    required this.isCaller,
    this.phase = CallPhase.outgoing,
  });
}

class CallService {
  CallService(this._socket);

  final SocketService _socket;

  RTCPeerConnection? _pc;
  MediaStream? localStream;
  MediaStream? remoteStream;
  ActiveCall? active;
  bool micMuted = false;
  bool cameraOff = false;

  final _iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  Future<void> startOutgoing({
    required int peerId,
    required String peerName,
    required CallMedia media,
    required String callId,
  }) async {
    await hangup(notify: false);
    active = ActiveCall(
      callId: callId,
      peerId: peerId,
      peerName: peerName,
      media: media,
      isCaller: true,
      phase: CallPhase.outgoing,
    );
    await _ensurePeerConnection();
    await _openMedia(media);
    _socket.inviteCall(
      toId: peerId,
      callId: callId,
      media: media == CallMedia.video ? 'video' : 'audio',
    );
  }

  Future<void> handleIncomingInvite({
    required String callId,
    required int fromId,
    required String fromName,
    required CallMedia media,
  }) async {
    if (active != null) {
      _socket.rejectCall(toId: fromId, callId: callId);
      return;
    }
    active = ActiveCall(
      callId: callId,
      peerId: fromId,
      peerName: fromName,
      media: media,
      isCaller: false,
      phase: CallPhase.incoming,
    );
  }

  Future<void> acceptIncoming() async {
    final call = active;
    if (call == null || call.phase != CallPhase.incoming) return;
    call.phase = CallPhase.connecting;
    await _ensurePeerConnection();
    await _openMedia(call.media);
    _socket.acceptCall(toId: call.peerId, callId: call.callId);
  }

  Future<void> onAcceptedByPeer() async {
    final call = active;
    if (call == null) return;
    call.phase = CallPhase.connecting;
    await _ensurePeerConnection();
    final offer = await _pc!.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': call.media == CallMedia.video,
    });
    await _pc!.setLocalDescription(offer);
    _socket.sendWebRtcSignal(
      toId: call.peerId,
      callId: call.callId,
      signal: {
        'type': 'offer',
        'sdp': offer.sdp,
      },
    );
  }

  Future<void> handleSignal(Map<String, dynamic> payload) async {
    final call = active;
    if (call == null) return;
    if (payload['callId'] != call.callId) return;
    final signal = Map<String, dynamic>.from(payload['signal'] as Map);
    await _ensurePeerConnection();

    final type = signal['type'] as String?;
    if (type == 'offer') {
      await _pc!.setRemoteDescription(
        RTCSessionDescription(signal['sdp'] as String, 'offer'),
      );
      final answer = await _pc!.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': call.media == CallMedia.video,
      });
      await _pc!.setLocalDescription(answer);
      _socket.sendWebRtcSignal(
        toId: call.peerId,
        callId: call.callId,
        signal: {'type': 'answer', 'sdp': answer.sdp},
      );
      call.phase = CallPhase.connected;
    } else if (type == 'answer') {
      await _pc!.setRemoteDescription(
        RTCSessionDescription(signal['sdp'] as String, 'answer'),
      );
      call.phase = CallPhase.connected;
    } else if (type == 'candidate') {
      final candidate = signal['candidate'];
      if (candidate != null) {
        await _pc!.addCandidate(
          RTCIceCandidate(
            candidate['candidate'] as String?,
            candidate['sdpMid'] as String?,
            candidate['sdpMLineIndex'] as int?,
          ),
        );
      }
    }
  }

  Future<void> rejectIncoming() async {
    final call = active;
    if (call == null) return;
    _socket.rejectCall(toId: call.peerId, callId: call.callId);
    await hangup(notify: false);
  }

  Future<void> hangup({bool notify = true}) async {
    final call = active;
    if (call != null && notify) {
      _socket.hangupCall(toId: call.peerId, callId: call.callId);
    }
    await localStream?.dispose();
    localStream = null;
    remoteStream = null;
    await _pc?.close();
    _pc = null;
    active = null;
    micMuted = false;
    cameraOff = false;
  }

  Future<void> toggleMute() async {
    micMuted = !micMuted;
    localStream?.getAudioTracks().forEach((t) => t.enabled = !micMuted);
  }

  Future<void> toggleCamera() async {
    cameraOff = !cameraOff;
    localStream?.getVideoTracks().forEach((t) => t.enabled = !cameraOff);
  }

  Future<void> _ensurePeerConnection() async {
    if (_pc != null) return;
    _pc = await createPeerConnection(_iceServers, {
      'mandatory': {},
      'optional': [
        {'DtlsSrtpKeyAgreement': true},
      ],
    });

    _pc!.onIceCandidate = (candidate) {
      final call = active;
      if (call == null || candidate.candidate == null) return;
      _socket.sendWebRtcSignal(
        toId: call.peerId,
        callId: call.callId,
        signal: {
          'type': 'candidate',
          'candidate': {
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          },
        },
      );
    };

    _pc!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteStream = event.streams[0];
      }
    };

    _pc!.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        active?.phase = CallPhase.connected;
      }
    };
  }

  Future<void> _openMedia(CallMedia media) async {
    final constraints = <String, dynamic>{
      'audio': true,
      'video': media == CallMedia.video
          ? {
              'facingMode': 'user',
              'width': 640,
              'height': 480,
            }
          : false,
    };
    localStream = await navigator.mediaDevices.getUserMedia(constraints);
    for (final track in localStream!.getTracks()) {
      await _pc!.addTrack(track, localStream!);
    }
  }
}
