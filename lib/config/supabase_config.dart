import 'package:flutter/foundation.dart';

class SupabaseConfig {
  static const String supabaseUrl = 'https://lxtfjrcjohspjmtncwvu.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx4dGZqcmNqb2hzcGptdG5jd3Z1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTU1NzA0MDIsImV4cCI6MjA3MTE0NjQwMn0.CV8NHLUY_6OVmpXwht_kusW9y527FWaFC-V6FjVMHSU';

  static const String profilePicturesBucket = 'profile-pictures';
  static const String assignmentFilesBucket = 'assignment-files';
  static const String courseMaterialsBucket = 'course-materials';
  static const String submissionFilesBucket = 'submission-files';

  static const int maxProfilePictureSize = 5 * 1024 * 1024;
  static const int maxAssignmentFileSize = 50 * 1024 * 1024;
  static const int maxCourseMaterialSize = 100 * 1024 * 1024;
  static const int maxSubmissionFileSize = 50 * 1024 * 1024;

  static const List<String> allowedImageTypes = [
    'image/jpeg',
    'image/png',
    'image/gif',
    'image/webp',
  ];

  static const List<String> allowedDocumentTypes = [
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'text/plain',
    'application/rtf',
  ];

  static const List<String> allowedAssignmentTypes = [
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'text/plain',
    'application/rtf',
    'image/jpeg',
    'image/png',
    'image/gif',
  ];

  static const String usersTable = 'users';
  static const String coursesTable = 'courses';
  static const String enrollmentsTable = 'enrollments';
  static const String assignmentsTable = 'assignments';
  static const String submissionsTable = 'submissions';
  static const String gradesTable = 'grades';
  static const String chatConversationsTable = 'chat_conversations';
  static const String chatParticipantsTable = 'chat_participants';
  static const String chatMessagesTable = 'chat_messages';
  static const String notificationsTable = 'notifications';
  static const String courseMaterialsTable = 'course_materials';
  static const String attendanceTable = 'attendance';

  static bool get isDebugMode => kDebugMode;

  static String getStorageBucketUrl(String bucketName) {
    return '$supabaseUrl/storage/v1/object/public/$bucketName';
  }

  static String getFileUrl(String bucketName, String filePath) {
    return '$supabaseUrl/storage/v1/object/public/$bucketName/$filePath';
  }

  static bool isValidFileType(String mimeType, List<String> allowedTypes) {
    return allowedTypes.contains(mimeType);
  }

  static bool isValidFileSize(int fileSize, int maxSize) {
    return fileSize <= maxSize;
  }

  static String getFileExtension(String mimeType) {
    switch (mimeType) {
      case 'application/pdf':
        return '.pdf';
      case 'application/msword':
        return '.doc';
      case 'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
        return '.docx';
      case 'text/plain':
        return '.txt';
      case 'application/rtf':
        return '.rtf';
      case 'image/jpeg':
        return '.jpg';
      case 'image/png':
        return '.png';
      case 'image/gif':
        return '.gif';
      case 'image/webp':
        return '.webp';
      default:
        return '';
    }
  }

  static String getMimeType(String fileExtension) {
    switch (fileExtension.toLowerCase()) {
      case '.pdf':
        return 'application/pdf';
      case '.doc':
        return 'application/msword';
      case '.docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case '.txt':
        return 'text/plain';
      case '.rtf':
        return 'application/rtf';
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }
}
