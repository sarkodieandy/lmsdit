// lib/models/message_model.dart
class Message {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final String? attachmentUrl; // nullable for optional attachments
  final DateTime timestamp; // message sent time
  final bool isRead; // ✅ added for read status

  Message({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    this.attachmentUrl,
    required this.timestamp,
    this.isRead = false, // ✅ default false
  });

  /// Create a Message from JSON
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      receiverId: json['receiver_id'] as String,
      content: json['content'] as String,
      attachmentUrl: json['attachment_url'] as String?, // optional
      timestamp: DateTime.parse(json['timestamp'] as String),
      isRead: json['is_read'] as bool? ?? false, // ✅ parse from DB
    );
  }

  /// Convert Message to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'attachment_url': attachmentUrl,
      'timestamp': timestamp.toIso8601String(),
      'is_read': isRead, // ✅ include in JSON
    };
  }

  /// ✅ Add copyWith for updates
  Message copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? content,
    String? attachmentUrl,
    DateTime? timestamp,
    bool? isRead,
  }) {
    return Message(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      content: content ?? this.content,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}
