// lib/providers/chat_provider.dart
import 'package:flutter/material.dart';
import 'dart:async';
import '../services/chat_service.dart';
import '../models/message_model.dart';
import '../models/chat_conversation_model.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _service = ChatService();

  List<Message> _messages = [];
  List<ChatConversation> _conversations = [];
  bool _isLoading = false;
  bool _isTyping = false;
  String? _error;

  List<Message> get messages => _messages;
  List<ChatConversation> get conversations => _conversations;
  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;
  String? get error => _error;

  /// Connect to chat and fetch initial messages
  Future<void> connectToChat(String conversationId) async {
    _setLoading(true);

    try {
      _messages = await _service.fetchMessages(conversationId);

      // Listen to real-time message updates
      _messagesSubscription?.cancel();
      _messagesSubscription = _service.getMessagesStream(conversationId).listen(
        (messages) {
          _messages = messages;
          notifyListeners();
        },
        onError: (error) {
          _setError("Real-time chat error: $error");
        },
      );
    } catch (e) {
      _setError("Failed to connect to chat: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Fetch conversations for a user
  Future<void> fetchConversations(String userId) async {
    _setLoading(true);
    try {
      _conversations = await _service.fetchConversations(userId);
    } catch (e) {
      _setError("Failed to fetch conversations: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Create or get conversation
  Future<String?> createOrGetConversation(
    String participant1Id,
    String participant2Id,
    String participant1Name,
    String participant2Name,
    String participant1Role,
    String participant2Role,
    String? courseId,
    String? courseName,
  ) async {
    try {
      return await _service.createOrGetConversation(
        participant1Id: participant1Id,
        participant2Id: participant2Id,
        participant1Name: participant1Name,
        participant2Name: participant2Name,
        participant1Role: participant1Role,
        participant2Role: participant2Role,
        courseId: courseId,
        courseName: courseName,
      );
    } catch (e) {
      _setError("Failed to create conversation: $e");
      return null;
    }
  }

  /// Connect to notifications
  Future<void> connectToNotifications(String userId) async {
    try {
      // Listen to real-time notification updates
      _conversationsSubscription?.cancel();
      _conversationsSubscription =
          _service.getConversationsStream(userId).listen(
        (conversations) {
          _conversations = conversations;
          notifyListeners();
        },
        onError: (error) {
          _setError("Real-time notifications error: $error");
        },
      );
      debugPrint("Connected to real-time notifications for user: $userId");
    } catch (e) {
      _setError("Notification connection failed: $e");
    }
  }

  /// Send a new message
  Future<void> sendMessage(
    String conversationId,
    String content,
    String? fileUrl,
    String receiverId,
  ) async {
    _setLoading(true);
    try {
      await _service.sendMessage(
        conversationId,
        content,
        fileUrl,
        receiverId,
      );
      // Refresh messages after sending
      await fetchMessages(conversationId);
    } catch (e) {
      _setError("Failed to send message: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Upload file/attachment
  Future<String?> uploadAttachment(String filePath, String assignmentId) async {
    _setLoading(true);
    try {
      return await _service.uploadAttachment(filePath);
    } catch (e) {
      _setError("Attachment upload failed: $e");
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Mark message as read
  Future<void> markMessageAsRead(
    String conversationId,
    String messageId,
  ) async {
    _setLoading(true);
    try {
      await _service.markMessageAsRead(conversationId, messageId);
      _messages = _messages
          .map((m) => m.id == messageId ? m.copyWith(isRead: true) : m)
          .toList();
    } catch (e) {
      _setError("Failed to mark message read: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh messages manually
  Future<void> fetchMessages(String conversationId) async {
    _setLoading(true);
    try {
      _messages = await _service.fetchMessages(conversationId);
    } catch (e) {
      _setError("Failed to fetch messages: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Mark conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    try {
      await _service.markConversationAsRead(conversationId);
      final index = _conversations.indexWhere((c) => c.id == conversationId);
      if (index != -1) {
        _conversations[index] = _conversations[index].copyWith(
          hasUnreadMessages: false,
          unreadCount: 0,
        );
        notifyListeners();
      }
    } catch (e) {
      _setError("Failed to mark conversation as read: $e");
    }
  }

  /// Send bulk message (for lecturers)
  Future<void> sendBulkMessage(
    String courseId,
    String content,
    String? fileUrl,
    List<String> studentIds,
  ) async {
    _setLoading(true);
    try {
      await _service.sendBulkMessage(
        courseId: courseId,
        content: content,
        fileUrl: fileUrl,
        studentIds: studentIds,
      );
    } catch (e) {
      _setError("Failed to send bulk message: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Toggle typing indicator
  void setTyping(bool typing) {
    _isTyping = typing;
    notifyListeners();
  }

  /// Helpers
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _error = message;
    notifyListeners();
  }

  StreamSubscription<List<Message>>? _messagesSubscription;
  StreamSubscription<List<ChatConversation>>? _conversationsSubscription;

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _conversationsSubscription?.cancel();
    super.dispose();
  }
}
