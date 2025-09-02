import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/course_model.dart';

class CourseService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Check if courses table exists and create it if it doesn't
  Future<void> ensureTableExists() async {
    try {
      // Try to query the table to see if it exists
      await _supabase.from('courses').select('id').limit(1);
      print('✅ [CourseService] Courses table exists');
    } catch (e) {
      if (e.toString().contains('relation "courses" does not exist')) {
        print('⚠️ [CourseService] Courses table does not exist. Please run the database setup.');
        throw Exception('Database table "courses" does not exist. Please run the database setup script first.');
      }
      rethrow;
    }
  }

  /// Test database connection and provide helpful error messages
  Future<void> testConnection() async {
    try {
      print('🔄 [CourseService] Testing database connection...');
      
      // Test basic connection
      final response = await _supabase.from('courses').select('id').limit(1);
      print('✅ [CourseService] Database connection successful');
      
    } catch (e) {
      print('❌ [CourseService] Database connection failed: $e');
      
      if (e.toString().contains('relation "courses" does not exist')) {
        throw Exception('''
Database Error: The "courses" table does not exist.

To fix this:
1. Go to your Supabase dashboard
2. Navigate to SQL Editor
3. Run the database_setup.sql script
4. Or manually create the courses table

See SUPABASE_DATABASE_SETUP.md for detailed instructions.
        ''');
      } else if (e.toString().contains('permission')) {
        throw Exception('''
Database Error: Permission denied.

To fix this:
1. Check your Supabase API keys
2. Ensure Row Level Security (RLS) policies are set up
3. Verify your user has the correct permissions
        ''');
      } else if (e.toString().contains('network')) {
        throw Exception('''
Database Error: Network connection failed.

To fix this:
1. Check your internet connection
2. Verify your Supabase URL is correct
3. Check if Supabase service is available
        ''');
      } else {
        throw Exception('Database connection failed: $e');
      }
    }
  }

  Future<String> createCourse(Map<String, dynamic> courseData) async {
    try {
      // First ensure the table exists
      await ensureTableExists();

      print('🔄 [CourseService] Creating course with data: $courseData');

      final response =
          await _supabase.from('courses').insert(courseData).select().single();

      print(
          '✅ [CourseService] Course created successfully with ID: ${response['id']}');
      return response['id'];
    } catch (e) {
      print('❌ [CourseService] Create course error: $e');
      print('❌ [CourseService] Error details: ${e.toString()}');

      // Provide more specific error information
      if (e.toString().contains('relation "courses" does not exist')) {
        throw Exception(
            'Database table "courses" does not exist. Please check your database setup.');
      } else if (e.toString().contains('column') &&
          e.toString().contains('does not exist')) {
        throw Exception(
            'Database column mismatch. Please check your database schema.');
      } else if (e.toString().contains('permission')) {
        throw Exception(
            'Database permission denied. Please check your user permissions.');
      } else if (e.toString().contains('network')) {
        throw Exception('Network error. Please check your connection.');
      } else {
        throw Exception('Failed to create course: $e');
      }
    }
  }

  Future<List<Course>> getAllCourses() async {
    try {
      final response = await _supabase
          .from('courses')
          .select()
          .eq('is_active', true)
          .eq('is_published', true)
          .order('created_at', ascending: false);

      return response.map((json) => Course.fromMap(json)).toList();
    } catch (e) {
      print('❌ [CourseService] Get all courses error: $e');
      return [];
    }
  }

  Future<Course?> getCourse(String courseId) async {
    try {
      final response =
          await _supabase.from('courses').select().eq('id', courseId).single();

      return Course.fromMap(response);
    } catch (e) {
      print('❌ [CourseService] Get course error: $e');
      return null;
    }
  }

  Future<List<Course>> getInstructorCourses(String instructorId) async {
    try {
      print('🔄 [CourseService] Fetching courses for instructor: $instructorId');
      
      // Add retry logic for network issues
      int retryCount = 0;
      const maxRetries = 3;
      
      while (retryCount < maxRetries) {
        try {
          final response = await Supabase.instance.client
              .from('courses')
              .select('*')
              .eq('lecturer_id', instructorId)
              .order('created_at', ascending: false);

          final List<dynamic> data = response as List<dynamic>;
          final courses = data.map((json) => Course.fromMap(json)).toList();
          
          print('✅ [CourseService] Successfully fetched ${courses.length} courses');
          return courses;
          
        } catch (e) {
          retryCount++;
          print('⚠️ [CourseService] Attempt $retryCount failed: $e');
          
          if (retryCount >= maxRetries) {
            throw Exception('Failed to fetch courses after $maxRetries attempts: $e');
          }
          
          // Wait before retrying (exponential backoff)
          await Future.delayed(Duration(milliseconds: 1000 * retryCount));
        }
      }
      
      throw Exception('Failed to fetch courses after $maxRetries attempts');
      
    } catch (e) {
      print('❌ [CourseService] Get instructor courses error: $e');
      
      // Return empty list instead of throwing to prevent app crashes
      if (e.toString().contains('HandshakeException') || 
          e.toString().contains('Connection terminated') ||
          e.toString().contains('Connection closed')) {
        print('🌐 [CourseService] Network connection issue detected, returning empty list');
        return [];
      }
      
      rethrow;
    }
  }

  Future<List<Course>> getEnrolledCourses(String studentId) async {
    try {
      final enrollments = await _supabase
          .from('enrollments')
          .select('course_id')
          .eq('student_id', studentId)
          .eq('status', 'enrolled');

      if (enrollments.isEmpty) return [];

      final courseIds = enrollments.map((e) => e['course_id']).toList();

      final response = await _supabase
          .from('courses')
          .select()
          .inFilter('id', courseIds)
          .eq('is_active', true)
          .order('created_at', ascending: false);

      return response.map((json) => Course.fromMap(json)).toList();
    } catch (e) {
      print('❌ [CourseService] Get enrolled courses error: $e');
      return [];
    }
  }

  Future<void> updateCourse(
      String courseId, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _supabase.from('courses').update(updates).eq('id', courseId);
    } catch (e) {
      print('❌ [CourseService] Update course error: $e');
      rethrow;
    }
  }

  Future<void> deleteCourse(String courseId) async {
    try {
      await _supabase.from('courses').delete().eq('id', courseId);
    } catch (e) {
      print('❌ [CourseService] Delete course error: $e');
      rethrow;
    }
  }

  Future<void> enrollStudent(String courseId, String studentId) async {
    try {
      await _supabase.from('enrollments').insert({
        'course_id': courseId,
        'student_id': studentId,
        'enrolled_at': DateTime.now().toIso8601String(),
        'status': 'enrolled',
      });
    } catch (e) {
      print('❌ [CourseService] Enroll student error: $e');
      rethrow;
    }
  }

  Future<void> unenrollStudent(String courseId, String studentId) async {
    try {
      await _supabase
          .from('enrollments')
          .delete()
          .eq('course_id', courseId)
          .eq('student_id', studentId);
    } catch (e) {
      print('❌ [CourseService] Unenroll student error: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getEnrolledStudents(
      String courseId) async {
    try {
      final response = await _supabase.from('enrollments').select('''
            *,
            users(name, email, role)
          ''').eq('course_id', courseId).eq('status', 'enrolled');

      return response;
    } catch (e) {
      print('❌ [CourseService] Get enrolled students error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getCourseStats(String courseId) async {
    try {
      final enrollments = await _supabase
          .from('enrollments')
          .select('status')
          .eq('course_id', courseId);

      final assignments = await _supabase
          .from('assignments')
          .select('is_published, has_submissions')
          .eq('course_id', courseId);

      final totalStudents = enrollments.length;
      final activeStudents =
          enrollments.where((e) => e['status'] == 'enrolled').length;
      final totalAssignments = assignments.length;
      final publishedAssignments =
          assignments.where((a) => a['is_published'] == true).length;
      final assignmentsWithSubmissions =
          assignments.where((a) => a['has_submissions'] == true).length;

      return {
        'total_students': totalStudents,
        'active_students': activeStudents,
        'total_assignments': totalAssignments,
        'published_assignments': publishedAssignments,
        'assignments_with_submissions': assignmentsWithSubmissions,
      };
    } catch (e) {
      print('❌ [CourseService] Get course stats error: $e');
      return {};
    }
  }

  Future<List<Course>> searchCourses(String query) async {
    try {
      final response = await _supabase
          .from('courses')
          .select()
          .or('title.ilike.%$query%,code.ilike.%$query%,description.ilike.%$query%')
          .eq('is_active', true)
          .eq('is_published', true)
          .order('created_at', ascending: false);

      return response.map((json) => Course.fromMap(json)).toList();
    } catch (e) {
      print('❌ [CourseService] Search courses error: $e');
      return [];
    }
  }

  Future<void> toggleCoursePublish(String courseId, bool isPublished) async {
    try {
      await _supabase.from('courses').update({
        'is_published': isPublished,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', courseId);
    } catch (e) {
      print('❌ [CourseService] Toggle course publish error: $e');
      rethrow;
    }
  }
}
