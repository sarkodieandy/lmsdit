import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/grade_model.dart';

class GradeService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Grade>?> fetchGrades(String studentId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments(title, max_score, course_id),
            assignments(courses(title))
          ''')
          .eq('student_id', studentId)
          .not('grade', 'is', null)
          .order('graded_at', ascending: false);

      return response.map((json) => Grade.fromJson(json)).toList();
    } catch (e) {
      print('❌ [GradeService] Fetch grades error: $e');
      return [];
    }
  }

  Future<List<Grade>?> fetchLecturerGrades(String lecturerId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments(title, max_score, course_id),
            assignments(courses(title, lecturer_id))
          ''')
          .eq('assignments.courses.lecturer_id', lecturerId)
          .order('submitted_at', ascending: false);

      return response.map((json) => Grade.fromJson(json)).toList();
    } catch (e) {
      print('❌ [GradeService] Fetch lecturer grades error: $e');
      return [];
    }
  }

  Future<void> assignGrade(Grade grade) async {
    try {
      await _supabase
          .from('submissions')
          .update({
            'grade': grade.grade,
            'feedback': grade.feedback,
            'graded_by': grade.gradedBy,
            'graded_at': DateTime.now().toIso8601String(),
            'status': 'graded',
          })
          .eq('assignment_id', grade.assignmentId)
          .eq('student_id', grade.studentId);

      if (grade.rubricScores.isNotEmpty) {
        for (final rubricScore in grade.rubricScores) {
          await _supabase.from('rubric_scores').insert({
            'submission_id': rubricScore.submissionId,
            'rubric_id': rubricScore.rubricId,
            'score': rubricScore.score,
            'feedback': rubricScore.feedback,
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }
    } catch (e) {
      print('❌ [GradeService] Assign grade error: $e');
      rethrow;
    }
  }

  Future<void> updateGrade(
      String submissionId, Map<String, dynamic> updates) async {
    try {
      await _supabase
          .from('submissions')
          .update(updates)
          .eq('id', submissionId);
    } catch (e) {
      print('❌ [GradeService] Update grade error: $e');
      rethrow;
    }
  }

  Future<void> deleteGrade(String submissionId) async {
    try {
      await _supabase.from('submissions').update({
        'grade': null,
        'feedback': null,
        'graded_by': null,
        'graded_at': null,
        'status': 'submitted',
      }).eq('id', submissionId);

      await _supabase
          .from('rubric_scores')
          .delete()
          .eq('submission_id', submissionId);
    } catch (e) {
      print('❌ [GradeService] Delete grade error: $e');
      rethrow;
    }
  }
}
