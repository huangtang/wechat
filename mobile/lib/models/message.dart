import 'user.dart';

enum MessageType { text, image, voice }

MessageType messageTypeFrom(String raw) {
  switch (raw) {
    case 'image':
      return MessageType.image;
    case 'voice':
      return MessageType.voice;
    default:
      return MessageType.text;
  }
}

String messageTypeTo(MessageType type) {
  switch (type) {
    case MessageType.image:
      return 'image';
    case MessageType.voice:
      return 'voice';
    case MessageType.text:
      return 'text';
  }
}

class ChatMessage {
  final int id;
  final int fromId;
  final int toId;
  final MessageType type;
  final String content;
  final int? durationMs;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.type,
    required this.content,
    this.durationMs,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as int,
      fromId: json['fromId'] as int,
      toId: json['toId'] as int,
      type: messageTypeFrom(json['type'] as String? ?? 'text'),
      content: json['content'] as String? ?? '',
      durationMs: json['durationMs'] as int?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class ConversationItem {
  final ChatUser peer;
  final ChatMessage lastMessage;

  const ConversationItem({
    required this.peer,
    required this.lastMessage,
  });
}
