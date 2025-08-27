// lib/services/chat_service.dart
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/message_model.dart';
import '../models/chat_conversation_model.dart';

class ChatService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get real-time stream of messages for a conversation
  Stream<List<Message>> getMessagesStream(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversationId', conversationId)
        .order('createdAt')
        .map((data) => data.map((json) => Message.fromJson(json)).toList());
  }

  // Get real-time stream of conversations for a user
  Stream<List<ChatConversation>> getConversationsStream(String userId) {
    return _supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('participant1Id', userId)
        .order('updatedAt', ascending: false)
        .map((data) =>
            data.map((json) => ChatConversation.fromJson(json)).toList());
  }

  // Fetch messages for a conversation
  Future<List<Message>> fetchMessages(String conversationId) async {
    try {
      final response = await _supabase
          .from('messages')
          .select()
          .eq('conversationId', conversationId)
          .order('createdAt');

      return response.map((json) => Message.fromJson(json)).toList();
    } catch (e) {
      print('❌ [ChatService] Fetch messages error: $e');
      return [];
    }
  }

  // Fetch conversations for a user
  Future<List<ChatConversation>> fetchConversations(String userId) async {
    try {
      final response = await _supabase
          .from('conversations')
          .select()
          .eq('participant1Id', userId)
          .order('updatedAt', ascending: false);

      return response.map((json) => ChatConversation.fromJson(json)).toList();
    } catch (e) {
      print('❌ [ChatService] Fetch conversations error: $e');
      return [];
    }
  }

  // Send a message
  Future<void> sendMessage(
    String conversationId,
    String content,
    String? fileUrl,
    String receiverId,
  ) async {
    try {
      final message = {
        'conversationId': conversationId,
        'senderId': _supabase.auth.currentUser!.id,
        'receiverId': receiverId,
        'content': content,
        'attachmentUrl': fileUrl,
        'isRead': false,
        'createdAt': DateTime.now().toIso8601String(),
      };

      await _supabase.from('messages').insert(message);

      // Update conversation's last message info
      await _supabase.from('conversations').update({
        'lastMessageTime': DateTime.now().toIso8601String(),
        'lastMessageContent': content,
        'hasUnreadMessages': true,
        'unreadCount': _supabase.rpc('increment_unread_count',
            params: {'conversation_id': conversationId}),
      }).eq('id', conversationId);
    } catch (e) {
      print('❌ [ChatService] Send message error: $e');
      rethrow;
    }
  }

  // Create or get existing conversation
  Future<String> createOrGetConversation({
    required String participant1Id,
    required String participant2Id,
    required String participant1Name,
    required String participant2Name,
    required String participant1Role,
    required String participant2Role,
    String? courseId,
    String? courseName,
  }) async {
    try {
      // Check if conversation already exists
      final existing = await _supabase
          .from('conversations')
          .select()
          .or('and(participant1Id.eq.$participant1Id,participant2Id.eq.$participant2Id),and(participant1Id.eq.$participant2Id,participant2Id.eq.$participant1Id)')
          .maybeSingle();

      if (existing != null) {
        return existing['id'];
      }

      // Create new conversation
      final response = await _supabase
          .from('conversations')
          .insert({
            'participant1Id': participant1Id,
            'participant2Id': participant2Id,
            'participant1Name': participant1Name,
            'participant2Name': participant2Name,
            'participant1Role': participant1Role,
            'participant2Role': participant2Role,
            'courseId': courseId,
            'courseName': courseName,
            'lastMessageTime': DateTime.now().toIso8601String(),
            'lastMessageContent': '',
            'hasUnreadMessages': false,
            'unreadCount': 0,
            'createdAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return response['id'];
    } catch (e) {
      print('❌ [ChatService] Create conversation error: $e');
      rethrow;
    }
  }

  // Upload attachment
  Future<String?> uploadAttachment(String filePath) async {
    try {
      final file = File(filePath);
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';

      final response = await _supabase.storage
          .from('chat_attachments')
          .upload(fileName, file);

      final url =
          _supabase.storage.from('chat_attachments').getPublicUrl(response);

      return url;
    } catch (e) {
      print('❌ [ChatService] Upload attachment error: $e');
      return null;
    }
  }

  // Mark message as read
  Future<void> markMessageAsRead(
      String conversationId, String messageId) async {
    try {
      await _supabase
          .from('messages')
          .update({'isRead': true}).eq('id', messageId);
    } catch (e) {
      print('❌ [ChatService] Mark message read error: $e');
    }
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    try {
      await _supabase.from('conversations').update({
        'hasUnreadMessages': false,
        'unreadCount': 0,
      }).eq('id', conversationId);
    } catch (e) {
      print('❌ [ChatService] Mark conversation read error: $e');
    }
  }

  // Send bulk message to multiple students
  Future<void> sendBulkMessage({
    required String courseId,
    required String content,
    String? fileUrl,
    required List<String> studentIds,
  }) async {
    try {
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      // Get current user details
      final userProfile = await _supabase
          .from('users')
          .select('name, role')
          .eq('id', currentUser.id)
          .single();

      final lecturerName = userProfile['name'];
      final lecturerRole = userProfile['role'];

      // Get course details
      final courseDetails = await _supabase
          .from('courses')
          .select('courseName')
          .eq('id', courseId)
          .single();

      final courseName = courseDetails['courseName'];

      // Send message to each student
      for (final studentId in studentIds) {
        // Get student details
        final studentProfile = await _supabase
            .from('users')
            .select('name, role')
            .eq('id', studentId)
            .single();

        final studentName = studentProfile['name'];
        final studentRole = studentProfile['role'];

        // Create or get conversation
        final conversationId = await createOrGetConversation(
          participant1Id: currentUser.id,
          participant2Id: studentId,
          participant1Name: lecturerName,
          participant2Name: studentName,
          participant1Role: lecturerRole,
          participant2Role: studentRole,
          courseId: courseId,
          courseName: courseName,
        );

        // Send message
        await sendMessage(conversationId, content, fileUrl, studentId);
      }
    } catch (e) {
      print('❌ [ChatService] Bulk message error: $e');
      rethrow;
    }
  }
}
