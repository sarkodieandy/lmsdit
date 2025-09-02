// lib/services/assignment_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/assignment_model.dart';
import 'dart:io';
import 'package:path/path.dart' as path;

class AssignmentService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  Future<String> createAssignment(Assignment assignment) async {
    try {
      print(
          '📤 [AssignmentService] Inserting assignment into database: ${assignment.title}');
      print('📤 [AssignmentService] Assignment data: ${assignment.toJson()}');

      // Remove the ID from the data since the database will generate it
      final assignmentData = Map<String, dynamic>.from(assignment.toJson());
      assignmentData.remove('id'); // Let the database generate the ID

      print(
          '📤 [AssignmentService] Cleaned data for database: $assignmentData');

      final response = await _supabase
          .from('assignments')
          .insert(assignmentData)
          .select()
          .single();

      print(
          '✅ [AssignmentService] Database insert successful. Response: $response');

      if (response['id'] == null || response['id'].toString().isEmpty) {
        throw Exception('Database did not return assignment ID');
      }

      return response['id'].toString();
    } catch (e) {
      print('❌ [AssignmentService] Create assignment error: $e');
      rethrow;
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

  Future<List<Assignment>> getStudentAssignments(String studentId) async {
    try {
      if (studentId.isEmpty) {
        print('⚠️ [AssignmentService] Empty student ID provided');
        return [];
      }

      final enrolledCourses = await _supabase
          .from('enrollments')
          .select('course_id')
          .eq('student_id', studentId)
          .eq('status', 'enrolled');

      if (enrolledCourses.isEmpty) {
        print(
            'ℹ️ [AssignmentService] No enrolled courses found for student: $studentId');
        return [];
      }

      final courseIds = enrolledCourses.map((e) => e['course_id']).toList();

      final response = await _supabase
          .from('assignments')
          .select('''
            *,
            courses(title, code)
          ''')
          .inFilter('course_id', courseIds)
          .eq('is_published', true)
          .order('due_date', ascending: true);

      final assignments = <Assignment>[];
      for (final json in response) {
        try {
          final assignment = Assignment.fromJson(json);
          assignments.add(assignment);
        } catch (e) {
          print('⚠️ [AssignmentService] Failed to parse assignment: $e');
          // Continue with other assignments instead of crashing
        }
      }

      return assignments;
    } catch (e) {
      print('❌ [AssignmentService] Get student assignments error: $e');
      return [];
    }
  }

  /// Get assignments for a specific course
  Future<List<Assignment>> getCourseAssignments(String courseId) async {
    try {
      if (courseId.isEmpty) {
        print('⚠️ [AssignmentService] Empty course ID provided');
        return [];
      }

      final response = await _supabase
          .from('assignments')
          .select('''
            *,
            courses(title, code)
          ''')
          .eq('course_id', courseId)
          .eq('is_published', true)
          .order('created_at', ascending: false);

      final assignments = <Assignment>[];
      for (final json in response) {
        try {
          final assignment = Assignment.fromJson(json);
          assignments.add(assignment);
        } catch (e) {
          print('⚠️ [AssignmentService] Failed to parse course assignment: $e');
          // Continue with other assignments instead of crashing
        }
      }

      return assignments;
    } catch (e) {
      print('❌ [AssignmentService] Get course assignments error: $e');
      return [];
    }
  }

  /// Get all assignments for a lecturer with course information
  Future<List<Assignment>> getLecturerAssignments(String lecturerId) async {
    try {
      if (lecturerId.isEmpty) {
        print('⚠️ [AssignmentService] Empty lecturer ID provided');
        return [];
      }

      print(
          '🔄 [AssignmentService] Fetching assignments for lecturer: $lecturerId');

      // Add retry logic for network issues
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          final response = await _supabase
              .from('assignments')
              .select('''
                *,
                courses(title, code, lecturer_id)
              ''')
              .eq('courses.lecturer_id', lecturerId)
              .order('created_at', ascending: false);

          final assignments = <Assignment>[];
          for (final json in response) {
            try {
              final assignment = Assignment.fromJson(json);
              assignments.add(assignment);
            } catch (e) {
              print(
                  '⚠️ [AssignmentService] Failed to parse lecturer assignment: $e');
              // Continue with other assignments instead of crashing
            }
          }

          print(
              '✅ [AssignmentService] Successfully fetched ${assignments.length} assignments');
          return assignments;
        } catch (e) {
          retryCount++;
          print('⚠️ [AssignmentService] Attempt $retryCount failed: $e');

          if (retryCount >= maxRetries) {
            throw Exception(
                'Failed to fetch assignments after $maxRetries attempts: $e');
          }

          // Wait before retrying (exponential backoff)
          await Future.delayed(Duration(milliseconds: 1000 * retryCount));
        }
      }

      throw Exception('Failed to fetch assignments after $maxRetries attempts');
    } catch (e) {
      print('❌ [AssignmentService] Get lecturer assignments error: $e');

      // Return empty list instead of throwing to prevent app crashes
      if (e.toString().contains('HandshakeException') ||
          e.toString().contains('Connection terminated') ||
          e.toString().contains('Connection closed') ||
          e.toString().contains('Network is unreachable')) {
        print(
            '🌐 [AssignmentService] Network connection issue detected, returning empty list');
        return [];
      }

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
      print('🔄 [AssignmentService] Starting submission upload...');

      final file = File(filePath);

      // Validate file exists and is readable
      if (!await file.exists()) {
        throw Exception('File does not exist: $filePath');
      }

      // Get file size and validate (20MB limit for assignments)
      final fileSize = await file.length();
      if (fileSize > 20 * 1024 * 1024) {
        throw Exception('File size too large. Maximum size is 20MB.');
      }

      final fileName = path.basename(filePath);
      final fileExtension = path.extension(filePath).toLowerCase();

      print(
          '📁 [AssignmentService] File: $fileName, Size: ${(fileSize / 1024 / 1024).toStringAsFixed(2)}MB');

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

      print('📤 [AssignmentService] Uploading to storage path: $storagePath');

      await bucket.upload(storagePath, file);
      final fileUrl = bucket.getPublicUrl(storagePath);

      print('✅ [AssignmentService] File uploaded successfully');

      print('💾 [AssignmentService] Saving submission to database...');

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

      print('🎉 [AssignmentService] Submission completed successfully');
    } catch (e) {
      print('❌ [AssignmentService] Upload submission error: $e');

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
      } else if (e.toString().contains('Invalid file type')) {
        throw Exception(
            'Invalid file type. Please upload PDF, Word, text, or archive files.');
      } else if (e.toString().contains('not authenticated')) {
        throw Exception('Authentication error. Please log in again.');
      } else {
        throw Exception('Upload failed: $e');
      }
    }
  }
}
