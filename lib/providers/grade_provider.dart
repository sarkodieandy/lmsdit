// lib/providers/grade_provider.dart
import 'package:flutter/material.dart';
import '../services/grade_service.dart';
import '../models/grade_model.dart';

class GradeProvider extends ChangeNotifier {
  List<Grade> _grades = [];
  bool _isLoading = false;
  String? _error;

  List<Grade> get grades => _grades;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final GradeService _service = GradeService();
  String? _lastUserId;

  GradeProvider();

  /// Fetch grades for student
  Future<void> fetchGrades(String studentId) async {
    _isLoading = true;
    _error = null;
    _lastUserId = studentId;
    notifyListeners();

    try {
      _grades = await _service.fetchGrades(studentId) ?? [];
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch grades for lecturer
  Future<void> fetchLecturerGrades(String lecturerId) async {
    _isLoading = true;
    _error = null;
    _lastUserId = lecturerId;
    notifyListeners();

    try {
      _grades = await _service.fetchLecturerGrades(lecturerId) ?? [];
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Retry fetch (works for both roles)
  Future<void> retryFetch({bool lecturer = false}) async {
    if (_lastUserId != null) {
      if (lecturer) {
        await fetchLecturerGrades(_lastUserId!);
      } else {
        await fetchGrades(_lastUserId!);
      }
    }
  }

  /// Assign grade (accepts a Grade object)
  Future<void> assignGrade(Grade grade) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.assignGrade(grade);

      // Refresh student's grades after assignment
      await fetchGrades(grade.studentId);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Clear grades
  void clearGrades() {
    _grades.clear();
    notifyListeners();
  }
}
