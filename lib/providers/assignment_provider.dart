// lib/providers/assignment_provider.dart
import 'package:flutter/material.dart';
import '../services/assignment_service.dart';
import '../models/assignment_model.dart';
import 'package:uuid/uuid.dart';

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
    if (userId.isEmpty) {
      _error = 'Invalid user ID provided';
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    _lastUserId = userId;
    notifyListeners();

    try {
      _assignments = await _service.getStudentAssignments(userId);
    } catch (e) {
      _error = 'Failed to fetch assignments: ${e.toString()}';
      print('❌ [AssignmentProvider] Fetch assignments error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Fetch assignments for lecturers
  Future<void> fetchLecturerAssignments(String lecturerId) async {
    if (lecturerId.isEmpty) {
      _error = 'Invalid lecturer ID provided';
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    _lastUserId = lecturerId;
    notifyListeners();

    try {
      _assignments = await _service.getLecturerAssignments(lecturerId);
    } catch (e) {
      _error = 'Failed to fetch assignments: ${e.toString()}';
      print('❌ [AssignmentProvider] Fetch lecturer assignments error: $e');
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
    print('🚀 [AssignmentProvider] Creating assignment: $title');
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final assignment = Assignment(
        id: const Uuid().v4(), // Generate a new UUID
        courseId: courseId,
        title: title,
        description: description,
        instructions: instructions,
        dueDate: dueDate,
        maxScore: maxScore,
        fileRequirements: fileRequirements,
        allowedFileTypes: ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
        maxFileSize: 10485760, // 10MB
        isPublished: true, // Set to true so it appears in the list
        isArchived: false,
        hasSubmissions: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      print(
          '📝 [AssignmentProvider] Assignment object created, calling service...');
      print('📝 [AssignmentProvider] Assignment data: ${assignment.toJson()}');

      final newAssignmentId = await _service.createAssignment(assignment);
      print('✅ [AssignmentProvider] Service returned ID: $newAssignmentId');

      // Create the assignment with the returned ID
      final createdAssignment = assignment.copyWith(id: newAssignmentId);

      // Add to local list immediately
      _assignments.add(createdAssignment);
      print(
          '📋 [AssignmentProvider] Added to local list. Total assignments: ${_assignments.length}');

      // Sort by creation date (newest first)
      _assignments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Also refresh from database to ensure consistency
      if (_lastUserId != null) {
        print(
            '🔄 [AssignmentProvider] Refreshing from database for user: $_lastUserId');
        await fetchLecturerAssignments(_lastUserId!);
        print(
            '✅ [AssignmentProvider] Database refresh complete. Total assignments: ${_assignments.length}');
      }

      _error = null;
    } catch (e) {
      _error = e.toString();
      print('❌ [AssignmentProvider] Create assignment error: $e');
    }

    _isLoading = false;
    notifyListeners();
    print(
        '🔔 [AssignmentProvider] Notified listeners. Final assignment count: ${_assignments.length}');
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

      await _service.uploadSubmission(assignmentId, filePath);

      // Refresh assignments to show updated submission status
      if (_lastUserId != null) {
        await fetchAssignments(_lastUserId!);
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
