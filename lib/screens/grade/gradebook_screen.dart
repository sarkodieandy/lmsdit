// lib/screens/grade/gradebook_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart'; // For generating IDs
import '../../providers/grade_provider.dart';
import '../../providers/assignment_provider.dart';
import '../../animations/fade_transition.dart';
import '../../widgets/custom_button.dart';
import '../../models/grade_model.dart';

class GradebookScreen extends StatefulWidget {
  const GradebookScreen({super.key});

  @override
  State<GradebookScreen> createState() => _GradebookScreenState();
}

class _GradebookScreenState extends State<GradebookScreen> {
  final _gradeController = TextEditingController();
  final _feedbackController = TextEditingController();
  String? _selectedAssignmentId;
  String? _selectedStudentId;

  @override
  void initState() {
    super.initState();
    final studentId = context.read<AuthProvider>().userId ?? '';
    context.read<GradeProvider>().fetchGrades(studentId);
  }

  @override
  void dispose() {
    _gradeController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  void _assignGrade(BuildContext context, GradeProvider provider) {
    if (_selectedAssignmentId != null &&
        _selectedStudentId != null &&
        _gradeController.text.isNotEmpty) {
      final gradeValue = double.tryParse(_gradeController.text);
      if (gradeValue != null && gradeValue >= 0 && gradeValue <= 100) {
        final uuid = const Uuid().v4();

        // Find assignment for title & course info
        final assignmentProvider = context.read<AssignmentProvider>();
        final assignment = assignmentProvider.assignments.firstWhere(
          (a) => a.id == _selectedAssignmentId,
        );

        final grade = Grade(
          id: uuid,
          assignmentId: _selectedAssignmentId!,
          studentId: _selectedStudentId!,
          assignmentTitle: assignment.title,
          studentName: null, // can be fetched later
          grade: gradeValue,
          feedback: _feedbackController.text,
          fileUrl: null,
          rubricScores: [],
          courseTitle: 'Course',
        );

        provider.assignGrade(grade).then((_) {
          _gradeController.clear();
          _feedbackController.clear();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Grade assigned')));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradesProvider = context.watch<GradeProvider>();
    final assignments = context.watch<AssignmentProvider>().assignments;
    final isLecturer = context.read<AuthProvider>().userRole == 'lecturer';

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          'Gradebook',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Navigate back to the appropriate dashboard based on user role
            final userRole = context.read<AuthProvider>().userRole;
            if (userRole == 'lecturer') {
              context.go('/lecturer-dashboard');
            } else {
              context.go('/student-dashboard');
            }
          },
        ),
      ),
      body: FadeTransitionAnimation(
        child: gradesProvider.isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading grades',
                ),
              )
            : gradesProvider.error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          gradesProvider.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                        ElevatedButton(
                          onPressed: () => gradesProvider.fetchGrades(
                            context.read<AuthProvider>().userId ?? '',
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        if (isLecturer)
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  decoration: const InputDecoration(
                                    labelText: 'Assignment',
                                    border: OutlineInputBorder(),
                                    hintText: 'Select assignment for grading',
                                  ),
                                  items: assignments
                                      .map(
                                        (a) => DropdownMenuItem(
                                          value: a.id,
                                          child: Text(a.title),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) => setState(
                                      () => _selectedAssignmentId = value),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  decoration: const InputDecoration(
                                    labelText: 'Student',
                                    border: OutlineInputBorder(),
                                    hintText: 'Select student for grading',
                                  ),
                                  items: [], // TODO: Fetch students dynamically
                                  onChanged: (value) => setState(
                                      () => _selectedStudentId = value),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _gradeController,
                                  decoration: const InputDecoration(
                                    labelText: 'Grade (0-100)',
                                    border: OutlineInputBorder(),
                                    hintText: 'Enter a grade (0–100)',
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    final grade = double.tryParse(value ?? '');
                                    if (grade == null ||
                                        grade < 0 ||
                                        grade > 100) {
                                      return 'Enter a valid grade (0-100)';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _feedbackController,
                                  decoration: const InputDecoration(
                                    labelText: 'Feedback',
                                    border: OutlineInputBorder(),
                                    hintText: 'Enter feedback here',
                                  ),
                                  maxLines: 3,
                                ),
                                const SizedBox(height: 16),
                                CustomButton(
                                  onPressed: () =>
                                      _assignGrade(context, gradesProvider),
                                  child: gradesProvider.isLoading
                                      ? const CircularProgressIndicator(
                                          color: Colors.white,
                                        )
                                      : const Text('Assign Grade'),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          height: 300,
                          child: gradesProvider.grades.isEmpty
                              ? const Center(
                                  child: Text(
                                    'No grades available',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: gradesProvider.grades.length,
                                  itemBuilder: (context, index) {
                                    final grade = gradesProvider.grades[index];
                                    return ListTile(
                                      title: Text(
                                        grade.assignmentTitle ?? 'Assignment',
                                        style: const TextStyle(
                                            color: Colors.white),
                                      ),
                                      subtitle: Text(
                                        'Grade: ${grade.grade}%',
                                        style:
                                            const TextStyle(color: Colors.grey),
                                      ),
                                      trailing: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: grade.grade >= 80
                                              ? Colors.green
                                              : grade.grade >= 60
                                                  ? Colors.orange
                                                  : Colors.red,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '${grade.grade}%',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
