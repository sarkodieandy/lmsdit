import 'package:flutter/foundation.dart';
import '../models/assignment.dart';

class AssignmentProvider with ChangeNotifier {
  List<Assignment> _assignments = [];

  List<Assignment> get assignments => _assignments;

  // Dummy data for demonstration
  AssignmentProvider() {
    _assignments = [
      Assignment(
        id: 'a1',
        title: 'Introduction to Flutter',
        description: 'Complete the introductory Flutter codelab.',
        dueDate: DateTime.now().add(const Duration(days: 7)),
      ),
      Assignment(
        id: 'a2',
        title: 'State Management with Provider',
        description: 'Implement state management in a small app using Provider.',
        dueDate: DateTime.now().add(const Duration(days: 14)),
      ),
    ];
  }

  void addAssignment(Assignment assignment) {
    _assignments.add(assignment);
    notifyListeners();
  }

  void submitAssignment(String assignmentId, String submissionDetails) {
    // In a real app, this would handle submission logic
    // For now, let's just print
    print('Assignment $assignmentId submitted with details: $submissionDetails');
    // You might update an assignment status or create a submission object here
    notifyListeners();
  }

  // You can add more methods for fetching assignments, grading, etc.
}