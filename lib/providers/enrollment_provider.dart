import 'package:flutter/foundation.dart';
import '../models/enrollment_model.dart';
import '../services/supabase_service.dart';

class EnrollmentProvider extends ChangeNotifier {
  List<Enrollment> _enrollments = [];
  bool _isLoading = false;
  String? _error;

  List<Enrollment> get enrollments => _enrollments;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Get enrollments for a specific student
  Future<void> fetchStudentEnrollments(String studentId) async {
    _setLoading(true);
    try {
      final response = await SupabaseService.getStudentEnrollments(studentId);
      _enrollments = response.map((e) => Enrollment.fromJson(e)).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Get enrollments for a specific course
  Future<void> fetchCourseEnrollments(String courseId) async {
    _setLoading(true);
    try {
      final response = await SupabaseService.getCourseEnrollments(courseId);
      _enrollments = response.map((e) => Enrollment.fromJson(e)).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Enroll a student in a course
  Future<bool> enrollStudent(String studentId, String courseId) async {
    try {
      await SupabaseService.enrollStudent(studentId, courseId);
      // Refresh enrollments
      await fetchStudentEnrollments(studentId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Update enrollment status
  Future<bool> updateEnrollmentStatus(
      String enrollmentId, String status) async {
    try {
      await SupabaseService.updateEnrollmentStatus(enrollmentId, status);
      // Refresh enrollments
      final enrollment = _enrollments.firstWhere((e) => e.id == enrollmentId);
      await fetchStudentEnrollments(enrollment.studentId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
