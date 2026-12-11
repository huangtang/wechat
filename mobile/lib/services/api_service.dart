import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/message.dart';
import '../models/user.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  String baseUrl;
  String? token;

  ApiService({required this.baseUrl, this.token});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _parse(http.Response res) async {
    Map<String, dynamic> body = {};
    if (res.body.isNotEmpty) {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    }
    if (res.statusCode >= 400) {
      throw ApiException(body['error'] as String? ?? '请求失败 (${res.statusCode})');
    }
    return body;
  }

  Future<({String token, ChatUser user})> register({
    required String username,
    required String password,
    required String displayName,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: _headers,
      body: jsonEncode({
        'username': username,
        'password': password,
        'displayName': displayName,
      }),
    );
    final body = await _parse(res);
    return (
      token: body['token'] as String,
      user: ChatUser.fromJson(body['user'] as Map<String, dynamic>),
    );
  }

  Future<({String token, ChatUser user})> login({
    required String username,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: _headers,
      body: jsonEncode({'username': username, 'password': password}),
    );
    final body = await _parse(res);
    return (
      token: body['token'] as String,
      user: ChatUser.fromJson(body['user'] as Map<String, dynamic>),
    );
  }

  Future<ChatUser> me() async {
    final res = await http.get(Uri.parse('$baseUrl/api/auth/me'), headers: _headers);
    final body = await _parse(res);
    return ChatUser.fromJson(body['user'] as Map<String, dynamic>);
  }

  Future<List<ChatUser>> listUsers() async {
    final res = await http.get(Uri.parse('$baseUrl/api/users'), headers: _headers);
    final body = await _parse(res);
    final list = body['users'] as List<dynamic>? ?? [];
    return list.map((e) => ChatUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<ConversationItem>> listConversations() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/messages/conversations'),
      headers: _headers,
    );
    final body = await _parse(res);
    final list = body['conversations'] as List<dynamic>? ?? [];
    return list.map((e) {
      final map = e as Map<String, dynamic>;
      return ConversationItem(
        peer: ChatUser.fromJson(map['peer'] as Map<String, dynamic>),
        lastMessage: ChatMessage.fromJson(map['lastMessage'] as Map<String, dynamic>),
      );
    }).toList();
  }

  Future<List<ChatMessage>> listMessages(int peerId, {int? beforeId}) async {
    final query = <String, String>{};
    if (beforeId != null) query['beforeId'] = '$beforeId';
    final uri = Uri.parse('$baseUrl/api/messages/with/$peerId')
        .replace(queryParameters: query.isEmpty ? null : query);
    final res = await http.get(uri, headers: _headers);
    final body = await _parse(res);
    final list = body['messages'] as List<dynamic>? ?? [];
    return list.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Offline catch-up: messages sent TO me with id > afterId.
  Future<({List<ChatMessage> messages, int latestId})> syncInbox({
    required int afterId,
  }) async {
    final uri = Uri.parse('$baseUrl/api/messages/sync').replace(
      queryParameters: {'afterId': '$afterId', 'limit': '200'},
    );
    final res = await http.get(uri, headers: _headers);
    final body = await _parse(res);
    final list = body['messages'] as List<dynamic>? ?? [];
    return (
      messages: list.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList(),
      latestId: body['latestId'] as int? ?? afterId,
    );
  }

  Future<String> uploadFile(File file) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/upload'));
    if (token != null) {
      req.headers['Authorization'] = 'Bearer $token';
    }
    req.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    final body = await _parse(res);
    return body['url'] as String;
  }

  String resolveUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    if (pathOrUrl.startsWith('/')) return '$baseUrl$pathOrUrl';
    return '$baseUrl/$pathOrUrl';
  }
}
