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
        .eq('conversation_id', conversationId)
        .order('sent_at')
        .map((data) => data.map((json) => Message.fromJson(json)).toList());
  }

  // Get real-time stream of conversations for a user
  Stream<List<ChatConversation>> getConversationsStream(String userId) {
    // For now, we'll use a simple approach that gets both types of conversations
    // In a production app, you might want to use a more sophisticated real-time approach
    return Stream.periodic(const Duration(seconds: 5), (_) async {
      return await fetchConversations(userId);
    }).asyncMap((future) => future);
  }

  // Fetch messages for a conversation
  Future<List<Message>> fetchMessages(String conversationId) async {
    try {
      final response = await _supabase
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('sent_at');

      return response.map((json) => Message.fromJson(json)).toList();
    } catch (e) {
      print('❌ [ChatService] Fetch messages error: $e');
      return [];
    }
  }

  // Fetch conversations for a user using the current schema with chat_participants
  Future<List<ChatConversation>> fetchConversations(String userId) async {
    try {
      // Get conversations where user is a participant
      final response = await _supabase
          .from('chat_participants')
          .select('''
            conversation_id,
            chat_conversations!inner(
              id,
              title,
              conversation_type,
              course_id,
              created_at,
              updated_at
            )
          ''')
          .eq('user_id', userId)
          .eq('is_active', true)
          .order('chat_conversations.updated_at', ascending: false);

      final conversations = <ChatConversation>[];

      for (final participant in response) {
        try {
          final conversationData = participant['chat_conversations'];
          if (conversationData != null) {
            // For now, we'll create a simplified conversation object
            // In a real app, you might want to fetch additional participant details
            final conversation = ChatConversation(
              id: conversationData['id'] ?? '',
              studentId:
                  userId, // Current user is always the student in this context
              lecturerId: '', // We'll need to fetch this separately if needed
              courseId: conversationData['course_id'],
              status: 'active',
              unreadCount: 0, // We'll need to calculate this separately
              createdAt: conversationData['created_at'] != null
                  ? DateTime.parse(conversationData['created_at'])
                  : DateTime.now(),
              updatedAt: conversationData['updated_at'] != null
                  ? DateTime.parse(conversationData['updated_at'])
                  : DateTime.now(),
            );
            conversations.add(conversation);
          }
        } catch (e) {
          print('⚠️ [ChatService] Failed to parse conversation: $e');
          // Continue with other conversations instead of crashing
        }
      }

      return conversations;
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
    String? fileName,
  ) async {
    try {
      final message = {
        'conversation_id': conversationId,
        'sender_id': _supabase.auth.currentUser!.id,
        'content': content,
        'message_type': fileUrl != null ? 'file' : 'text',
        'file_url': fileUrl,
        'file_name': fileName,
        'is_read': false,
        'sent_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('messages').insert(message);

      // Update conversation's updated_at timestamp
      await _supabase.from('chat_conversations').update({
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', conversationId);
    } catch (e) {
      print('❌ [ChatService] Send message error: $e');
      rethrow;
    }
  }

  // Create or get existing conversation using the current schema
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
      // Check if conversation already exists between these participants
      final existing = await _supabase.from('chat_participants').select('''
            conversation_id,
            chat_conversations!inner(id)
          ''').eq('user_id', participant1Id).eq('is_active', true);

      if (existing.isNotEmpty) {
        // Check if participant2 is also in any of these conversations
        for (final participant in existing) {
          final conversationId = participant['conversation_id'];
          final participant2Check = await _supabase
              .from('chat_participants')
              .select('conversation_id')
              .eq('conversation_id', conversationId)
              .eq('user_id', participant2Id)
              .eq('is_active', true)
              .maybeSingle();

          if (participant2Check != null) {
            return conversationId;
          }
        }
      }

      // Create new conversation
      final conversationResponse = await _supabase
          .from('chat_conversations')
          .insert({
            'title': '$participant1Name & $participant2Name',
            'conversation_type': 'direct',
            'course_id': courseId,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final conversationId = conversationResponse['id'];

      // Add both participants to the conversation
      await _supabase.from('chat_participants').insert([
        {
          'conversation_id': conversationId,
          'user_id': participant1Id,
          'joined_at': DateTime.now().toIso8601String(),
          'is_active': true,
        },
        {
          'conversation_id': conversationId,
          'user_id': participant2Id,
          'joined_at': DateTime.now().toIso8601String(),
          'is_active': true,
        },
      ]);

      return conversationId;
    } catch (e) {
      print('❌ [ChatService] Create conversation error: $e');
      rethrow;
    }
  }

  // Upload attachment
  Future<String?> uploadAttachment(String filePath) async {
    try {
      print('🔄 [ChatService] Starting attachment upload...');

      final file = File(filePath);

      // Validate file exists and is readable
      if (!await file.exists()) {
        throw Exception('File does not exist: $filePath');
      }

      // Get file size and validate
      final fileSize = await file.length();
      if (fileSize > 10 * 1024 * 1024) {
        // 10MB limit
        throw Exception('File size too large. Maximum size is 10MB.');
      }

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';

      print('📁 [ChatService] Uploading to path: $fileName');

      final response = await _supabase.storage
          .from('chat_attachments')
          .upload(fileName, file);

      print('✅ [ChatService] File uploaded successfully');

      final url =
          _supabase.storage.from('chat_attachments').getPublicUrl(response);

      print('🔗 [ChatService] Public URL generated: $url');

      return url;
    } catch (e) {
      print('❌ [ChatService] Upload attachment error: $e');

      // Provide more specific error information
      if (e.toString().contains('permission')) {
        throw Exception('Storage permission denied. Please try again.');
      } else if (e.toString().contains('network')) {
        throw Exception(
            'Network error during upload. Please check your connection.');
      } else if (e.toString().contains('storage')) {
        throw Exception('Storage service error. Please try again later.');
      } else if (e.toString().contains('size')) {
        throw Exception('File size too large. Please select a smaller file.');
      } else {
        throw Exception('Upload failed: $e');
      }
    }
  }

  // Mark message as read
  Future<void> markMessageAsRead(
      String conversationId, String messageId) async {
    try {
      await _supabase
          .from('messages')
          .update({'is_read': true}).eq('id', messageId);
    } catch (e) {
      print('❌ [ChatService] Mark message read error: $e');
    }
  }

  // Mark conversation as read
  Future<void> markConversationAsRead(String conversationId) async {
    try {
      await _supabase.rpc('mark_conversation_as_read', params: {
        'p_conversation_id': conversationId,
        'p_user_id': _supabase.auth.currentUser!.id,
      });
    } catch (e) {
      print('❌ [ChatService] Mark conversation read error: $e');
    }
  }

  // Get unread count for a user
  Future<int> getUnreadCount(String userId) async {
    try {
      final result = await _supabase.rpc('get_unread_message_count', params: {
        'p_user_id': userId,
      });
      return result as int;
    } catch (e) {
      print('❌ [ChatService] Get unread count error: $e');
      return 0;
    }
  }

  // Disconnect from chat
  void disconnectFromChat() {
    // Cleanup any active subscriptions if needed
  }
}
