import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config.dart';
import '../models/message.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/call_service.dart';
import '../services/socket_service.dart';

class AppState extends ChangeNotifier {
  final ApiService api = ApiService(baseUrl: AppConfig.defaultServerUrl);
  final SocketService socket = SocketService();
  late final CallService calls = CallService(socket);

  ChatUser? me;
  String? token;
  String serverUrl = AppConfig.defaultServerUrl;
  bool bootstrapping = true;
  String? lastError;

  List<ConversationItem> conversations = [];
  List<ChatUser> contacts = [];
  Set<int> onlineIds = {};
  final Map<int, List<ChatMessage>> _messageCache = {};
  final Map<int, bool> typingPeers = {};

  VoidCallback? onIncomingCall;
  VoidCallback? onCallUpdated;

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    serverUrl = AppConfig.normalizeBaseUrl(
      prefs.getString('serverUrl') ?? AppConfig.defaultServerUrl,
    );
    api.baseUrl = serverUrl;
    token = prefs.getString('token');
    final userJson = prefs.getString('user');
    if (token != null && userJson != null) {
      try {
        me = ChatUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
        api.token = token;
        await _connectRealtime();
        await refreshHome();
      } catch (e) {
        await logout(silent: true);
        lastError = e.toString();
      }
    }
    bootstrapping = false;
    notifyListeners();
  }

  Future<void> saveServerUrl(String url) async {
    serverUrl = AppConfig.normalizeBaseUrl(url);
    api.baseUrl = serverUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('serverUrl', serverUrl);
    notifyListeners();
  }

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (token == null || me == null) {
      await prefs.remove('token');
      await prefs.remove('user');
      return;
    }
    await prefs.setString('token', token!);
    await prefs.setString('user', jsonEncode(me!.toJson()));
    await prefs.setString('serverUrl', serverUrl);
  }

  Future<void> register({
    required String username,
    required String password,
    required String displayName,
  }) async {
    lastError = null;
    final result = await api.register(
      username: username,
      password: password,
      displayName: displayName,
    );
    token = result.token;
    me = result.user;
    api.token = token;
    await _persistSession();
    await _connectRealtime();
    await refreshHome();
    notifyListeners();
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    lastError = null;
    final result = await api.login(username: username, password: password);
    token = result.token;
    me = result.user;
    api.token = token;
    await _persistSession();
    await _connectRealtime();
    await refreshHome();
    notifyListeners();
  }

  Future<void> logout({bool silent = false}) async {
    socket.disconnect();
    await calls.hangup(notify: false);
    token = null;
    me = null;
    api.token = null;
    conversations = [];
    contacts = [];
    _messageCache.clear();
    await _persistSession();
    if (!silent) notifyListeners();
  }

  Future<void> refreshHome() async {
    if (token == null) return;
    conversations = await api.listConversations();
    contacts = await api.listUsers();
    notifyListeners();
  }

  Future<List<ChatMessage>> loadMessages(int peerId, {bool force = false}) async {
    if (!force && _messageCache.containsKey(peerId)) {
      return _messageCache[peerId]!;
    }
    final list = await api.listMessages(peerId);
    _messageCache[peerId] = list;
    notifyListeners();
    return list;
  }

  List<ChatMessage> cachedMessages(int peerId) =>
      List.unmodifiable(_messageCache[peerId] ?? const []);

  Future<void> sendText(int peerId, String text) async {
    final content = text.trim();
    if (content.isEmpty) return;
    await _send(peerId: peerId, type: 'text', content: content);
  }

  Future<void> sendImage(int peerId, File file) async {
    final url = await api.uploadFile(file);
    await _send(peerId: peerId, type: 'image', content: url);
  }

  Future<void> sendVoice(int peerId, File file, int durationMs) async {
    final url = await api.uploadFile(file);
    await _send(
      peerId: peerId,
      type: 'voice',
      content: url,
      durationMs: durationMs,
    );
  }

  Future<void> _send({
    required int peerId,
    required String type,
    required String content,
    int? durationMs,
  }) async {
    final result = await socket.sendMessage(
      toId: peerId,
      type: type,
      content: content,
      durationMs: durationMs,
    );
    final message = ChatMessage.fromJson(
      Map<String, dynamic>.from(result['message'] as Map),
    );
    _upsertMessage(message);
  }

  void notifyTyping(int peerId, bool isTyping) {
    socket.sendTyping(peerId, isTyping);
  }

  Future<void> startCall({
    required ChatUser peer,
    required CallMedia media,
  }) async {
    final callId = const Uuid().v4();
    await calls.startOutgoing(
      peerId: peer.id,
      peerName: peer.displayName,
      media: media,
      callId: callId,
    );
    onCallUpdated?.call();
    notifyListeners();
  }

  Future<void> acceptCall() async {
    await calls.acceptIncoming();
    onCallUpdated?.call();
    notifyListeners();
  }

  Future<void> rejectCall() async {
    await calls.rejectIncoming();
    onCallUpdated?.call();
    notifyListeners();
  }

  Future<void> hangupCall() async {
    await calls.hangup();
    onCallUpdated?.call();
    notifyListeners();
  }

  Future<void> _connectRealtime() async {
    if (token == null) return;
    socket.connect(
      baseUrl: serverUrl,
      token: token!,
      onConnect: () {},
      onError: (e) {
        lastError = e.toString();
        notifyListeners();
      },
      onMessage: (payload) {
        final message = ChatMessage.fromJson(
          Map<String, dynamic>.from(payload['message'] as Map),
        );
        _upsertMessage(message);
      },
      onPresence: (payload) {
        final ids = (payload['onlineIds'] as List<dynamic>? ?? [])
            .map((e) => e as int)
            .toSet();
        onlineIds = ids;
        notifyListeners();
      },
      onTyping: (payload) {
        final fromId = payload['fromId'] as int?;
        if (fromId == null) return;
        typingPeers[fromId] = payload['isTyping'] == true;
        notifyListeners();
        if (payload['isTyping'] == true) {
          Timer(const Duration(seconds: 3), () {
            if (typingPeers[fromId] == true) {
              typingPeers[fromId] = false;
              notifyListeners();
            }
          });
        }
      },
      onCallInvite: (payload) async {
        final from = ChatUser.fromJson(
          Map<String, dynamic>.from(payload['from'] as Map),
        );
        await calls.handleIncomingInvite(
          callId: payload['callId'] as String,
          fromId: from.id,
          fromName: from.displayName,
          media: payload['media'] == 'video' ? CallMedia.video : CallMedia.audio,
        );
        onIncomingCall?.call();
        onCallUpdated?.call();
        notifyListeners();
      },
      onCallAccept: (payload) async {
        if (calls.active?.callId != payload['callId']) return;
        await calls.onAcceptedByPeer();
        onCallUpdated?.call();
        notifyListeners();
      },
      onCallReject: (_) async {
        await calls.hangup(notify: false);
        onCallUpdated?.call();
        notifyListeners();
      },
      onCallHangup: (_) async {
        await calls.hangup(notify: false);
        onCallUpdated?.call();
        notifyListeners();
      },
      onWebRtcSignal: (payload) async {
        await calls.handleSignal(payload);
        onCallUpdated?.call();
        notifyListeners();
      },
    );
  }

  void _upsertMessage(ChatMessage message) {
    if (me == null) return;
    final peerId = message.fromId == me!.id ? message.toId : message.fromId;
    final list = List<ChatMessage>.from(_messageCache[peerId] ?? const []);
    if (list.any((m) => m.id == message.id)) {
      return;
    }
    list.add(message);
    _messageCache[peerId] = list;

    ChatUser? peer = contacts.cast<ChatUser?>().firstWhere(
          (u) => u?.id == peerId,
          orElse: () => null,
        );
    peer ??= conversations
        .cast<ConversationItem?>()
        .firstWhere((c) => c?.peer.id == peerId, orElse: () => null)
        ?.peer;
    peer ??= ChatUser(
      id: peerId,
      username: 'user$peerId',
      displayName: '用户$peerId',
    );

    conversations = [
      ConversationItem(peer: peer, lastMessage: message),
      ...conversations.where((c) => c.peer.id != peerId),
    ];
    notifyListeners();
  }
}
