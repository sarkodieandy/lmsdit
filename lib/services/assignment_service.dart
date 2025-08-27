// lib/services/assignment_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/assignment_model.dart';
import 'dart:io';
import 'package:path/path.dart' as path;

class AssignmentService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  Future<String> createAssignment(Assignment assignment) async {
    try {
      final response = await _supabase
          .from('assignments')
          .insert(assignment.toJson())
          .select()
          .single();

      return response['id'];
    } catch (e) {
      print('❌ [AssignmentService] Create assignment error: $e');
      rethrow;
    }
  }

  Future<List<Assignment>> getCourseAssignments(String courseId) async {
    try {
      final response = await _supabase
          .from('assignments')
          .select()
          .eq('course_id', courseId)
          .order('created_at', ascending: false);

      return response.map((json) => Assignment.fromJson(json)).toList();
    } catch (e) {
      print('❌ [AssignmentService] Get course assignments error: $e');
      return [];
    }
  }

  Future<Assignment?> getAssignment(String assignmentId) async {
    try {
      final response = await _supabase
          .from('assignments')
          .select()
          .eq('id', assignmentId)
          .single();

      return Assignment.fromJson(response);
    } catch (e) {
      print('❌ [AssignmentService] Get assignment error: $e');
      return null;
    }
  }

  Future<void> updateAssignment(
      String assignmentId, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _supabase
          .from('assignments')
          .update(updates)
          .eq('id', assignmentId);
    } catch (e) {
      print('❌ [AssignmentService] Update assignment error: $e');
      rethrow;
    }
  }

  Future<void> deleteAssignment(String assignmentId) async {
    try {
      await _supabase.from('assignments').delete().eq('id', assignmentId);
    } catch (e) {
      print('❌ [AssignmentService] Delete assignment error: $e');
      rethrow;
    }
  }

  Future<List<Assignment>> getInstructorAssignments(String instructorId) async {
    try {
      final response = await _supabase
          .from('assignments')
          .select('''
            *,
            courses!inner(lecturer_id)
          ''')
          .eq('courses.lecturer_id', instructorId)
          .order('created_at', ascending: false);

      return response.map((json) => Assignment.fromJson(json)).toList();
    } catch (e) {
      print('❌ [AssignmentService] Get instructor assignments error: $e');
      return [];
    }
  }

  Future<List<Assignment>> getStudentAssignments(String studentId) async {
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
          .select()
          .inFilter('course_id', courseIds)
          .eq('is_published', true)
          .order('due_date', ascending: true);

      return response.map((json) => Assignment.fromJson(json)).toList();
    } catch (e) {
      print('❌ [AssignmentService] Get student assignments error: $e');
      return [];
    }
  }

  Future<String?> uploadAssignmentFile(
      String filePath, String assignmentId) async {
    try {
      final file = File(filePath);
      final fileName =
          '${assignmentId}_${DateTime.now().millisecondsSinceEpoch}_${path.basename(filePath)}';

      final response = await _supabase.storage
          .from('assignment_files')
          .upload(fileName, file);

      final url =
          _supabase.storage.from('assignment_files').getPublicUrl(response);

      return url;
    } catch (e) {
      print('❌ [AssignmentService] Upload file error: $e');
      return null;
    }
  }

  Future<void> toggleAssignmentStatus(
      String assignmentId, bool isPublished) async {
    try {
      await _supabase.from('assignments').update({
        'is_published': isPublished,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', assignmentId);
    } catch (e) {
      print('❌ [AssignmentService] Toggle status error: $e');
      rethrow;
    }
  }

  Future<void> archiveAssignment(String assignmentId) async {
    try {
      await _supabase.from('assignments').update({
        'is_archived': true,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', assignmentId);
    } catch (e) {
      print('❌ [AssignmentService] Archive assignment error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAssignmentStats(String assignmentId) async {
    try {
      final submissions = await _supabase
          .from('submissions')
          .select('grade, submitted_at, status')
          .eq('assignment_id', assignmentId);

      if (submissions.isEmpty) {
        return {
          'total_submissions': 0,
          'graded_submissions': 0,
          'average_grade': 0.0,
          'on_time_submissions': 0,
          'late_submissions': 0,
        };
      }

      final totalSubmissions = submissions.length;
      final gradedSubmissions =
          submissions.where((s) => s['grade'] != null).length;
      final grades = submissions
          .where((s) => s['grade'] != null)
          .map((s) => s['grade'] as int)
          .toList();
      final averageGrade = grades.isNotEmpty
          ? grades.reduce((a, b) => a + b) / grades.length
          : 0.0;
      final onTimeSubmissions =
          submissions.where((s) => s['status'] == 'submitted').length;
      final lateSubmissions =
          submissions.where((s) => s['status'] == 'late').length;

      return {
        'total_submissions': totalSubmissions,
        'graded_submissions': gradedSubmissions,
        'average_grade': averageGrade,
        'on_time_submissions': onTimeSubmissions,
        'late_submissions': lateSubmissions,
      };
    } catch (e) {
      print('❌ [AssignmentService] Get stats error: $e');
      return {};
    }
  }

  Future<void> uploadSubmission(String assignmentId, String filePath) async {
    try {
      final file = File(filePath);
      final fileName = path.basename(filePath);
      final fileExtension = path.extension(filePath).toLowerCase();

      if (!['.pdf', '.doc', '.docx', '.txt', '.zip', '.rar']
          .contains(fileExtension)) {
        throw Exception(
            'Invalid file type. Please upload PDF, Word, text, or archive files.');
      }

      final storage = Supabase.instance.client.storage;
      final bucket = storage.from('submissions');

      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final storagePath = 'assignments/$assignmentId/$userId/$fileName';

      await bucket.upload(storagePath, file);
      final fileUrl = bucket.getPublicUrl(storagePath);

      await Supabase.instance.client.from('submissions').insert({
        'assignment_id': assignmentId,
        'student_id': userId,
        'file_url': fileUrl,
        'file_name': fileName,
        'submitted_at': DateTime.now().toIso8601String(),
        'status': 'submitted',
      });

      await Supabase.instance.client
          .from('assignments')
          .update({'has_submissions': true}).eq('id', assignmentId);
    } catch (e) {
      throw Exception('Failed to upload submission: $e');
    }
  }
}
