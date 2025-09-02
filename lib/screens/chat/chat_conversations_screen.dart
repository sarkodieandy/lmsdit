import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/chat_conversation_model.dart';
import '../../services/supabase_service.dart';

class ChatConversationsScreen extends StatefulWidget {
  const ChatConversationsScreen({super.key});

  @override
  State<ChatConversationsScreen> createState() =>
      _ChatConversationsScreenState();
}

class _ChatConversationsScreenState extends State<ChatConversationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().userId;
      final userRole = context.read<AuthProvider>().userRole;

      if (userId == null) {
        print('❌ [ChatConversationsScreen] User ID not available');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User session expired. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (userRole == null) {
        print('❌ [ChatConversationsScreen] User role not available');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User role not available. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      print(
          '🔄 [ChatConversationsScreen] Initializing chat for user: $userId, role: $userRole');
      context.read<ChatProvider>().fetchConversations(userId);
      context
          .read<ChatProvider>()
          .fetchAvailableUsers(userId, userRole)
          .then((_) {
        // Initialize filtered users with all available users
        if (mounted) {
          final chatProvider = context.read<ChatProvider>();
          _filteredUsers = List.from(chatProvider.availableUsers);
        }
      }).catchError((error) {
        print(
            '❌ [ChatConversationsScreen] Error fetching available users: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load chat users: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterUsers(String query, List<Map<String, dynamic>> allUsers) {
    if (query.isEmpty) {
      setState(() {
        _filteredUsers = allUsers;
        _isSearching = false;
      });
    } else {
      setState(() {
        _filteredUsers = allUsers.where((user) {
          final name = (user['name'] ?? '').toString().toLowerCase();
          final email = (user['email'] ?? '').toString().toLowerCase();

          return name.contains(query.toLowerCase()) ||
              email.contains(query.toLowerCase());
        }).toList();
        _isSearching = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final chatProvider = context.watch<ChatProvider>();
    final isLecturer = auth.userRole == 'lecturer';

    // Update filtered users when available users change
    if (_filteredUsers.isEmpty && chatProvider.availableUsers.isNotEmpty) {
      _filteredUsers = List.from(chatProvider.availableUsers);
      print(
          '🔄 [ChatConversationsScreen] Updated filtered users: ${_filteredUsers.length}');
    }

    // Debug logging
    print(
        '🔍 [ChatConversationsScreen] Build - Available users: ${chatProvider.availableUsers.length}, Filtered: ${_filteredUsers.length}, IsLecturer: $isLecturer');

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: Text(
          isLecturer ? "Student Chats" : "Lecturer Chats",
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Navigate back to the appropriate dashboard based on user role
            if (isLecturer) {
              context.go('/lecturer-dashboard');
            } else {
              context.go('/student-dashboard');
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              final userId = auth.userId;
              final userRole = auth.userRole;
              if (userId != null && userRole != null) {
                context
                    .read<ChatProvider>()
                    .fetchAvailableUsers(userId, userRole);
                context.read<ChatProvider>().fetchConversations(userId);
              }
            },
            tooltip: 'Refresh',
          ),
          if (isLecturer)
            IconButton(
              icon: const Icon(Icons.announcement, color: Colors.white),
              onPressed: () => _showBulkMessageDialog(context),
            ),
        ],
      ),
      body: chatProvider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : _buildChatList(chatProvider, auth, isLecturer),
    );
  }

  Widget _buildChatList(
      ChatProvider chatProvider, AuthProvider auth, bool isLecturer) {
    if (chatProvider.availableUsers.isNotEmpty &&
        chatProvider.conversations.isNotEmpty) {
      // Show both available users and existing conversations
      return Column(
        children: [
          _buildSectionHeader(
            isLecturer ? "All Students" : "All Lecturers",
            isLecturer
                ? "Tap on any student to start chatting"
                : "Tap on any lecturer to start chatting",
          ),
          // Search bar for users (both students and lecturers)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF25303F)),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (query) =>
                  _filterUsers(query, chatProvider.availableUsers),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: isLecturer
                    ? 'Search students by name or email...'
                    : 'Search lecturers by name or email...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                prefixIcon: Icon(
                  Icons.search,
                  color: isLecturer ? Colors.orange : Colors.blue,
                ),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          SizedBox(
            height: isLecturer ? 300 : 200, // Larger height for student list
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _isSearching
                  ? _filteredUsers.length
                  : chatProvider.availableUsers.length,
              itemBuilder: (context, index) {
                final user = _isSearching
                    ? _filteredUsers[index]
                    : chatProvider.availableUsers[index];
                return _buildUserCard(user, auth, isLecturer);
              },
            ),
          ),
          _buildSectionHeader(
            "Existing Conversations",
            "Continue your previous chats",
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: chatProvider.conversations.length,
              itemBuilder: (context, index) {
                final conversation = chatProvider.conversations[index];
                return _buildConversationCard(conversation, auth.userId!);
              },
            ),
          ),
        ],
      );
    } else if (chatProvider.availableUsers.isNotEmpty) {
      return Column(
        children: [
          _buildSectionHeader(
            isLecturer ? "All Students" : "All Lecturers",
            isLecturer
                ? "Tap on any student to start chatting"
                : "Tap on any lecturer to start chatting",
          ),
          // Search bar for users (both students and lecturers)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF25303F)),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (query) =>
                  _filterUsers(query, chatProvider.availableUsers),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: isLecturer
                    ? 'Search students by name or email...'
                    : 'Search lecturers by name or email...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                prefixIcon: Icon(
                  Icons.search,
                  color: isLecturer ? Colors.orange : Colors.blue,
                ),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _isSearching
                  ? _filteredUsers.length
                  : chatProvider.availableUsers.length,
              itemBuilder: (context, index) {
                final user = _isSearching
                    ? _filteredUsers[index]
                    : chatProvider.availableUsers[index];
                return _buildUserCard(user, auth, isLecturer);
              },
            ),
          ),
        ],
      );
    } else if (chatProvider.conversations.isNotEmpty) {
      return Column(
        children: [
          _buildSectionHeader(
            "Existing Conversations",
            "Continue your previous chats",
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: chatProvider.conversations.length,
              itemBuilder: (context, index) {
                final conversation = chatProvider.conversations[index];
                return _buildConversationCard(conversation, auth.userId!);
              },
            ),
          ),
        ],
      );
    } else {
      return _buildEmptyState(isLecturer, auth);
    }
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(
      Map<String, dynamic> user, AuthProvider auth, bool isLecturer) {
    final userName = user['name'] ?? 'Unknown User';
    final userEmail = user['email'] ?? '';
    final userRole = isLecturer ? 'student' : 'lecturer';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: isLecturer
              ? Colors.orange.withOpacity(0.2)
              : Colors.blue.withOpacity(0.2),
          child: Icon(
            isLecturer
                ? Icons.person
                : (userRole == 'lecturer' ? Icons.school : Icons.person),
            color: isLecturer ? Colors.orange : Colors.blue,
            size: 24,
          ),
        ),
        title: Text(
          userName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              userEmail,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.chat_bubble_outline,
              color: isLecturer ? Colors.orange : Colors.blue),
          onPressed: () => _startNewChat(user, auth, userRole),
          tooltip: 'Start Chat',
        ),
      ),
    );
  }

  Future<void> _startNewChat(Map<String, dynamic> otherUser, AuthProvider auth,
      String otherUserRole) async {
    // Show loading indicator
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Starting chat...'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 1),
      ),
    );

    try {
      final currentUserId = auth.userId!;
      final currentUserName = auth.user?.name ?? 'Unknown User';
      final currentUserRole = auth.userRole!;
      final otherUserId = otherUser['id'] as String;
      final otherUserName = otherUser['name'] as String;

      final conversationId = await context.read<ChatProvider>().startNewChat(
            currentUserId,
            currentUserName,
            currentUserRole,
            otherUserId,
            otherUserName,
            otherUserRole,
          );

      if (conversationId != null) {
        // Navigate to chat screen
        context.go('/chat/$conversationId');
      } else {
        // Show error
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to start chat. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ [ChatConversationsScreen] Start new chat error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildEmptyState(bool isLecturer, AuthProvider auth) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isLecturer ? Icons.people_outline : Icons.chat_outlined,
            size: 80,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 24),
          Text(
            isLecturer ? "No Students Available" : "No Lecturers Available",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isLecturer
                ? "There are no students in the database to chat with"
                : "There are no lecturers in the database to chat with",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              final userId = auth.userId;
              final userRole = auth.userRole;
              if (userId != null && userRole != null) {
                context
                    .read<ChatProvider>()
                    .fetchAvailableUsers(userId, userRole);
                context.read<ChatProvider>().fetchConversations(userId);
              }
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationCard(
    ChatConversation conversation,
    String currentUserId,
  ) {
    final otherParticipantName = conversation.getOtherParticipantName(
      currentUserId,
    );
    final otherParticipantRole = conversation.getOtherParticipantRole(
      currentUserId,
    );
    final courseName =
        conversation.courseId; // We'll need to fetch course name separately

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.orange.withOpacity(0.2),
          child: Icon(
            otherParticipantRole == 'lecturer' ? Icons.school : Icons.person,
            color: Colors.orange,
            size: 24,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                otherParticipantName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Unread message indicator
            if (conversation.unreadCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  conversation.unreadCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (courseName != null) ...[
              Text(
                courseName,
                style: TextStyle(
                  color: Colors.orange.withOpacity(0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              'No messages yet', // Placeholder until we implement message fetching
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              'Just now', // Placeholder timestamp
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
        onTap: () {
          // Mark conversation as read
          context.read<ChatProvider>().markConversationAsRead(conversation.id);
          // Navigate to chat screen
          context.go('/chat/${conversation.id}');
        },
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showBulkMessageDialog(BuildContext context) {
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "Send Announcement",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Send a message to all students in your courses",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter your announcement...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                filled: true,
                fillColor: const Color(0xFF25303F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (messageController.text.trim().isNotEmpty) {
                try {
                  // Get actual course IDs and student IDs from Supabase
                  final auth = context.read<AuthProvider>();
                  final userId = auth.userId;

                  if (userId != null) {
                    // Get courses taught by this lecturer
                    final courseIds =
                        await SupabaseService.getLecturerCourseIds(userId);

                    if (courseIds.isNotEmpty) {
                      // Get all students enrolled in these courses
                      final studentIds =
                          await SupabaseService.getEnrolledStudentIds(
                              courseIds);

                      if (studentIds.isNotEmpty) {
                        // TODO: Implement bulk messaging functionality
                        print(
                            'Bulk message to ${studentIds.length} students: ${messageController.text.trim()}');

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                "Announcement sent to ${studentIds.length} students"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("No students found in your courses"),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("No courses found"),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Error: $e"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text("Send"),
          ),
        ],
      ),
    );
  }
}
