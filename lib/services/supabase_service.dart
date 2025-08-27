import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static User? get currentUser => _supabase.auth.currentUser;

  static String? get userId => _supabase.auth.currentUser?.id;

  static Future<List<String>> getLecturerCourseIds(String lecturerId) async {
    try {
      final response = await _supabase
          .from('courses')
          .select('id')
          .eq('lecturer_id', lecturerId);
      
      return response.map((c) => c['id'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer course IDs error: $e');
      return [];
    }
  }

  static Future<List<String>> getEnrolledStudentIds(List<String> courseIds) async {
    try {
      if (courseIds.isEmpty) return [];
      
      final response = await _supabase
          .from('enrollments')
          .select('student_id')
          .inFilter('course_id', courseIds)
          .eq('status', 'enrolled');
      
      return response.map((e) => e['student_id'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Get enrolled student IDs error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getUserNotifications(String userId) async {
    try {
      final response = await _supabase
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get user notifications error: $e');
      return [];
    }
  }

  static Future<void> createNotification(Map<String, dynamic> data) async {
    try {
      await _supabase.from('notifications').insert(data);
    } catch (e) {
      print('❌ [SupabaseService] Create notification error: $e');
      rethrow;
    }
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (e) {
      print('❌ [SupabaseService] Mark notification as read error: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getUnreadCount(String userId) async {
    try {
      final response = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);
      
      return {'count': response.length};
    } catch (e) {
      print('❌ [SupabaseService] Get unread count error: $e');
      return {'count': 0};
    }
  }

  static Future<List<Map<String, dynamic>>> getStudentGrades(String studentId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments!inner(title, max_score),
            courses!inner(title)
          ''')
          .eq('student_id', studentId)
          .not('grade', 'is', null)
          .order('graded_at', ascending: false);
      
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get student grades error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getLecturerGrades(String lecturerId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments!inner(title, max_score),
            courses!inner(title, lecturer_id)
          ''')
          .eq('courses.lecturer_id', lecturerId)
          .order('submitted_at', ascending: false);
      
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer grades error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getAcademicStats(String studentId) async {
    try {
      final result = await _supabase.rpc('get_academic_stats', params: {
        'student_uuid': studentId,
      });
      
      return result as Map<String, dynamic>?;
    } catch (e) {
      print('❌ [SupabaseService] Get academic stats error: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getEnrolledCourses(String studentId) async {
    try {
      final response = await _supabase
          .from('enrollments')
          .select('''
            *,
            courses!inner(title, code, description, credits)
          ''')
          .eq('student_id', studentId)
          .eq('status', 'enrolled')
          .order('enrolled_at', ascending: false);
      
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get enrolled courses error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getStudentAssignments(String studentId) async {
    try {
      final enrolledCourses = await _supabase
          .from('enrollments')
          .select('course_id')
          .eq('student_id', studentId)
          .eq('status', 'enrolled');
      
      if (enrolledCourses.isEmpty) return [];
      
      final courseIds = enrolledCourses.map((e) => e['course_id']).toList();
      
      final response = await _supabase
          .from('assignments')
          .select('''
            *,
            courses!inner(title, code)
          ''')
          .inFilter('course_id', courseIds)
          .eq('is_published', true)
          .order('due_date', ascending: true);
      
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get student assignments error: $e');
      return [];
    }
  }
}
