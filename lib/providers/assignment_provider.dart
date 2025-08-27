// lib/providers/assignment_provider.dart
import 'package:flutter/material.dart';
import '../services/assignment_service.dart';
import '../models/assignment_model.dart';
import '../services/auth_service.dart';

class AssignmentProvider extends ChangeNotifier {
  List<Assignment> _assignments = [];
  bool _isLoading = false;
  String? _error;

  List<Assignment> get assignments => _assignments;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final AssignmentService _service = AssignmentService();
  String? _lastUserId;

  AssignmentProvider();

  /// Fetch assignments for students
  Future<void> fetchAssignments(String userId) async {
    _isLoading = true;
    _error = null;
    _lastUserId = userId;
    notifyListeners();

    try {
      _assignments = await _service.getStudentAssignments(userId);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch assignments for lecturers
  Future<void> fetchLecturerAssignments(String lecturerId) async {
    _isLoading = true;
    _error = null;
    _lastUserId = lecturerId;
    notifyListeners();

    try {
      _assignments = await _service.getInstructorAssignments(lecturerId);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Retry fetch (works for both student and lecturer)
  Future<void> retryFetch({bool lecturer = false}) async {
    if (_lastUserId != null) {
      if (lecturer) {
        await fetchLecturerAssignments(_lastUserId!);
      } else {
        await fetchAssignments(_lastUserId!);
      }
    }
  }

  /// Create a new assignment
  Future<void> createAssignment(
    String courseId,
    String title,
    String description,
    String instructions,
    DateTime dueDate,
    int maxScore,
    List<String> fileRequirements,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final assignment = Assignment(
        id: '', // Will be set by the service
        courseId: courseId,
        title: title,
        description: description,
        instructions: instructions,
        dueDate: dueDate,
        maxScore: maxScore,
        fileRequirements: fileRequirements,
        allowedFileTypes: ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
        maxFileSize: 10485760, // 10MB
        isPublished: false,
        isArchived: false,
        hasSubmissions: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _service.createAssignment(assignment);

      // Refresh the list
      if (_lastUserId != null) {
        await fetchLecturerAssignments(_lastUserId!);
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Edit an existing assignment
  Future<void> editAssignment(
    String assignmentId,
    String title,
    String description,
    String instructions,
    DateTime deadline,
    List<String> fileRequirements,
    List<Rubric> rubrics,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updates = {
        'title': title,
        'description': description,
        'instructions': instructions,
        'deadline': deadline.toIso8601String(),
        'fileRequirements': fileRequirements,
        'rubrics': rubrics.map((r) => r.toJson()).toList(),
      };

      await _service.updateAssignment(assignmentId, updates);

      // Refresh the list
      if (_lastUserId != null) {
        await fetchLecturerAssignments(_lastUserId!);
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Delete an assignment
  Future<void> deleteAssignment(String assignmentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.deleteAssignment(assignmentId);

      // Remove from local list
      _assignments.removeWhere((a) => a.id == assignmentId);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Get assignment by ID
  Assignment? getAssignmentById(String id) {
    try {
      return _assignments.firstWhere((a) => a.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Clear assignments
  void clearAssignments() {
    _assignments.clear();
    notifyListeners();
  }

  Future<void> uploadSubmission(String assignmentId, String filePath) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final assignmentService = AssignmentService();
      await assignmentService.uploadSubmission(assignmentId, filePath);

      // Refresh assignments to show updated submission status
      await fetchAssignments(AuthService.userId!);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
}
