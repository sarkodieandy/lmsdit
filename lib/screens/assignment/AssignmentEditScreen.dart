// lib/screens/assignment_edit_screen.dart
import 'package:flutter/material.dart';
import 'package:myapp/models/assignment_model.dart';
import 'package:myapp/providers/assignment_provider.dart';
import 'package:myapp/widgets/custom_button.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart'; // ✅ Needed for context.go()

class AssignmentEditScreen extends StatefulWidget {
  final String? assignmentId;
  final String courseId;
  const AssignmentEditScreen({
    super.key,
    this.assignmentId,
    required this.courseId,
  });

  @override
  State<AssignmentEditScreen> createState() => _AssignmentEditScreenState();
}

class _AssignmentEditScreenState extends State<AssignmentEditScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _fileRequirementsController = TextEditingController();
  final _rubricsController = TextEditingController();
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    if (widget.assignmentId != null) {
      final assignment = context
          .read<AssignmentProvider>()
          .assignments
          .firstWhere((a) => a.id == widget.assignmentId);
      _titleController.text = assignment.title;
      _descriptionController.text = assignment.description;
      _instructionsController.text = ''; // instructions field removed
      _fileRequirementsController.text = assignment.fileRequirements.join(', ');
      _rubricsController.text = ''; // rubrics field removed
      _deadline = assignment.dueDate;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    _fileRequirementsController.dispose();
    _rubricsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.assignmentId == null ? 'Create Assignment' : 'Edit Assignment',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Semantics(
              label: 'Assignment title input',
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
            ),
            Semantics(
              label: 'Assignment description input',
              child: TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ),
            Semantics(
              label: 'Assignment instructions input',
              child: TextField(
                controller: _instructionsController,
                decoration: const InputDecoration(labelText: 'Instructions'),
              ),
            ),
            Semantics(
              label: 'File requirements input',
              child: TextField(
                controller: _fileRequirementsController,
                decoration: const InputDecoration(
                  labelText: 'File Requirements (comma-separated)',
                ),
              ),
            ),
            Semantics(
              label: 'Rubrics input',
              child: TextField(
                controller: _rubricsController,
                decoration: const InputDecoration(
                  labelText: 'Rubrics (criteria:max_score;...)',
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2030),
                );
                if (date != null) setState(() => _deadline = date);
              },
              child: Text(
                _deadline?.toString().substring(0, 10) ?? 'Select Deadline',
              ),
            ),
            CustomButton(
              onPressed: () {
                final fileRequirements = _fileRequirementsController.text
                    .split(',')
                    .map((s) => s.trim())
                    .toList();
                final maxScore = 100; // Default max score

                if (widget.assignmentId == null) {
                  context.read<AssignmentProvider>().createAssignment(
                        widget.courseId,
                        _titleController.text,
                        _descriptionController.text,
                        '', // instructions - can extend later
                        _deadline!,
                        maxScore,
                        fileRequirements,
                      );
                } else {
                  context.read<AssignmentProvider>().editAssignment(
                    widget.assignmentId!,
                    _titleController.text,
                    _descriptionController.text,
                    '', // instructions - can extend later
                    _deadline!,
                    fileRequirements,
                    [], // rubrics - empty for now
                  );
                }
                context.go('/lecturer_dashboard');
              },
              child: Text(widget.assignmentId == null ? 'Create' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }
}
