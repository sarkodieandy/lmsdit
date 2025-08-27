import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/course_model.dart';

class CourseService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  Future<String> createCourse(Map<String, dynamic> courseData) async {
    try {
      final response = await _supabase
          .from('courses')
          .insert(courseData)
          .select()
          .single();
      
      return response['id'];
    } catch (e) {
      print('❌ [CourseService] Create course error: $e');
      rethrow;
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
      final response = await _supabase
          .from('courses')
          .select()
          .eq('id', courseId)
          .single();
      
      return Course.fromMap(response);
    } catch (e) {
      print('❌ [CourseService] Get course error: $e');
      return null;
    }
  }

  Future<List<Course>> getInstructorCourses(String instructorId) async {
    try {
      final response = await _supabase
          .from('courses')
          .select()
          .eq('lecturer_id', instructorId)
          .order('created_at', ascending: false);
      
      return response.map((json) => Course.fromMap(json)).toList();
    } catch (e) {
      print('❌ [CourseService] Get instructor courses error: $e');
      return [];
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

  Future<void> updateCourse(String courseId, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _supabase
          .from('courses')
          .update(updates)
          .eq('id', courseId);
    } catch (e) {
      print('❌ [CourseService] Update course error: $e');
      rethrow;
    }
  }

  Future<void> deleteCourse(String courseId) async {
    try {
      await _supabase
          .from('courses')
          .delete()
          .eq('id', courseId);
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

  Future<List<Map<String, dynamic>>> getEnrolledStudents(String courseId) async {
    try {
      final response = await _supabase
          .from('enrollments')
          .select('''
            *,
            users!inner(name, email, role)
          ''')
          .eq('course_id', courseId)
          .eq('status', 'enrolled');
      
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
      final activeStudents = enrollments.where((e) => e['status'] == 'enrolled').length;
      final totalAssignments = assignments.length;
      final publishedAssignments = assignments.where((a) => a['is_published'] == true).length;
      final assignmentsWithSubmissions = assignments.where((a) => a['has_submissions'] == true).length;
      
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
      await _supabase
          .from('courses')
          .update({
            'is_published': isPublished,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', courseId);
    } catch (e) {
      print('❌ [CourseService] Toggle course publish error: $e');
      rethrow;
    }
  }
}
