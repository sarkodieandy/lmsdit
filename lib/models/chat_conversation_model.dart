class ChatConversation {
  final String id;
  final String participant1Id;
  final String participant2Id;
  final String participant1Name;
  final String participant2Name;
  final String participant1Role; // 'student' or 'lecturer'
  final String participant2Role;
  final String? courseId; // optional, for course-related chats
  final String? courseName;
  final DateTime lastMessageTime;
  final String lastMessageContent;
  final bool hasUnreadMessages;
  final int unreadCount;

  ChatConversation({
    required this.id,
    required this.participant1Id,
    required this.participant2Id,
    required this.participant1Name,
    required this.participant2Name,
    required this.participant1Role,
    required this.participant2Role,
    this.courseId,
    this.courseName,
    required this.lastMessageTime,
    required this.lastMessageContent,
    this.hasUnreadMessages = false,
    this.unreadCount = 0,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id'] ?? '',
      participant1Id: json['participant1_id'] ?? '',
      participant2Id: json['participant2_id'] ?? '',
      participant1Name: json['participant1_name'] ?? '',
      participant2Name: json['participant2_name'] ?? '',
      participant1Role: json['participant1_role'] ?? '',
      participant2Role: json['participant2_role'] ?? '',
      courseId: json['course_id'],
      courseName: json['course_name'],
      lastMessageTime: json['last_message_time'] != null
          ? DateTime.parse(json['last_message_time'])
          : DateTime.now(),
      lastMessageContent: json['last_message_content'] ?? '',
      hasUnreadMessages: json['has_unread_messages'] ?? false,
      unreadCount: json['unread_count'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'participant1_id': participant1Id,
      'participant2_id': participant2Id,
      'participant1_name': participant1Name,
      'participant2_role': participant2Role,
      'participant1_role': participant1Role,
      'participant2_name': participant2Name,
      'course_id': courseId,
      'course_name': courseName,
      'last_message_time': lastMessageTime.toIso8601String(),
      'last_message_content': lastMessageContent,
      'has_unread_messages': hasUnreadMessages,
      'unread_count': unreadCount,
    };
  }

  // Get the other participant's info based on current user ID
  String getOtherParticipantId(String currentUserId) {
    return currentUserId == participant1Id ? participant2Id : participant1Id;
  }

  String getOtherParticipantName(String currentUserId) {
    return currentUserId == participant1Id
        ? participant2Name
        : participant1Name;
  }

  String getOtherParticipantRole(String currentUserId) {
    return currentUserId == participant1Id
        ? participant2Role
        : participant1Role;
  }

  // Check if current user is a lecturer
  bool isLecturer(String currentUserId) {
    if (currentUserId == participant1Id) {
      return participant1Role == 'lecturer';
    } else if (currentUserId == participant2Id) {
      return participant2Role == 'lecturer';
    }
    return false;
  }

  // Check if current user is a student
  bool isStudent(String currentUserId) {
    if (currentUserId == participant1Id) {
      return participant1Role == 'student';
    } else if (currentUserId == participant2Id) {
      return participant2Role == 'student';
    }
    return false;
  }

  ChatConversation copyWith({
    String? id,
    String? participant1Id,
    String? participant2Id,
    String? participant1Name,
    String? participant2Name,
    String? participant1Role,
    String? participant2Role,
    String? courseId,
    String? courseName,
    DateTime? lastMessageTime,
    String? lastMessageContent,
    bool? hasUnreadMessages,
    int? unreadCount,
  }) {
    return ChatConversation(
      id: id ?? this.id,
      participant1Id: participant1Id ?? this.participant1Id,
      participant2Id: participant2Id ?? this.participant2Id,
      participant1Name: participant1Name ?? this.participant1Name,
      participant2Name: participant2Name ?? this.participant2Name,
      participant1Role: participant1Role ?? this.participant1Role,
      participant2Role: participant2Role ?? this.participant2Role,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessageContent: lastMessageContent ?? this.lastMessageContent,
      hasUnreadMessages: hasUnreadMessages ?? this.hasUnreadMessages,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
