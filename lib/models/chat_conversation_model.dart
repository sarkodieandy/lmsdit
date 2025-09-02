class ChatConversation {
  final String id;
  final String studentId;
  final String lecturerId;
  final String? courseId;
  final String status;
  final int unreadCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  ChatConversation({
    required this.id,
    required this.studentId,
    required this.lecturerId,
    this.courseId,
    required this.status,
    this.unreadCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id'] ?? '',
      studentId: json['student_id'] ?? '',
      lecturerId: json['lecturer_id'] ?? '',
      courseId: json['course_id'],
      status: json['status'] ?? 'active',
      unreadCount: json['unread_count'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'lecturer_id': lecturerId,
      'course_id': courseId,
      'status': status,
      'unread_count': unreadCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Get the other participant's info based on current user ID
  String getOtherParticipantId(String currentUserId) {
    return currentUserId == studentId ? lecturerId : studentId;
  }

  // Check if current user is a lecturer
  bool isLecturer(String currentUserId) {
    return currentUserId == lecturerId;
  }

  // Check if current user is a student
  bool isStudent(String currentUserId) {
    return currentUserId == studentId;
  }

  // Get the role of the current user
  String getUserRole(String currentUserId) {
    return isLecturer(currentUserId) ? 'lecturer' : 'student';
  }

  // Get the name of the other participant (this would need to be fetched separately)
  String getOtherParticipantName(String currentUserId) {
    // This would need to be implemented by fetching user details
    return 'User'; // Placeholder
  }

  // Get the role of the other participant
  String getOtherParticipantRole(String currentUserId) {
    return isLecturer(currentUserId) ? 'student' : 'lecturer';
  }

  // Check if conversation is active
  bool get isActive => status == 'active';

  // Check if conversation is resolved
  bool get isResolved => status == 'resolved';

  // Check if conversation is archived
  bool get isArchived => status == 'archived';
}
