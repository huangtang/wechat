import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

typedef JsonMap = Map<String, dynamic>;

class SocketService {
  io.Socket? _socket;
  String? _baseUrl;
  String? _token;

  bool get connected => _socket?.connected == true;

  void connect({
    required String baseUrl,
    required String token,
    required void Function(JsonMap) onMessage,
    required void Function(JsonMap) onPresence,
    required void Function(JsonMap) onTyping,
    required void Function(JsonMap) onCallInvite,
    required void Function(JsonMap) onCallAccept,
    required void Function(JsonMap) onCallReject,
    required void Function(JsonMap) onCallHangup,
    required void Function(JsonMap) onWebRtcSignal,
    void Function()? onConnect,
    void Function(dynamic)? onError,
  }) {
    disconnect();
    _baseUrl = baseUrl;
    _token = token;
    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .enableForceNew()
          .build(),
    );

    _socket!
      ..onConnect((_) => onConnect?.call())
      ..onConnectError((e) => onError?.call(e))
      ..onError((e) => onError?.call(e))
      ..on('message:new', (data) => onMessage(Map<String, dynamic>.from(data as Map)))
      ..on('presence:update', (data) => onPresence(Map<String, dynamic>.from(data as Map)))
      ..on('typing', (data) => onTyping(Map<String, dynamic>.from(data as Map)))
      ..on('call:invite', (data) => onCallInvite(Map<String, dynamic>.from(data as Map)))
      ..on('call:accept', (data) => onCallAccept(Map<String, dynamic>.from(data as Map)))
      ..on('call:reject', (data) => onCallReject(Map<String, dynamic>.from(data as Map)))
      ..on('call:hangup', (data) => onCallHangup(Map<String, dynamic>.from(data as Map)))
      ..on('webrtc:signal', (data) => onWebRtcSignal(Map<String, dynamic>.from(data as Map)))
      ..connect();
  }

  Future<JsonMap> sendMessage({
    required int toId,
    required String type,
    required String content,
    int? durationMs,
  }) async {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      throw Exception('未连接服务器');
    }
    final completer = Completer<JsonMap>();
    socket.emitWithAck(
      'message:send',
      {
        'toId': toId,
        'type': type,
        'content': content,
        if (durationMs != null) 'durationMs': durationMs,
      },
      ack: (data) {
        final map = Map<String, dynamic>.from(data as Map);
        if (map['ok'] != true) {
          completer.completeError(Exception(map['error'] ?? '发送失败'));
        } else {
          completer.complete(map);
        }
      },
    );
    return completer.future.timeout(const Duration(seconds: 15));
  }

  void sendTyping(int toId, bool isTyping) {
    _socket?.emit('typing', {'toId': toId, 'isTyping': isTyping});
  }

  void inviteCall({
    required int toId,
    required String callId,
    required String media,
  }) {
    _socket?.emit('call:invite', {
      'toId': toId,
      'callId': callId,
      'media': media,
    });
  }

  void acceptCall({required int toId, required String callId}) {
    _socket?.emit('call:accept', {'toId': toId, 'callId': callId});
  }

  void rejectCall({required int toId, required String callId}) {
    _socket?.emit('call:reject', {'toId': toId, 'callId': callId});
  }

  void hangupCall({required int toId, required String callId}) {
    _socket?.emit('call:hangup', {'toId': toId, 'callId': callId});
  }

  void sendWebRtcSignal({
    required int toId,
    required String callId,
    required Map<String, dynamic> signal,
  }) {
    _socket?.emit('webrtc:signal', {
      'toId': toId,
      'callId': callId,
      'signal': signal,
    });
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }

  String? get baseUrl => _baseUrl;
  String? get token => _token;
}
