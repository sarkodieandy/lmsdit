// lib/screens/assignment/create_assignment_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../providers/assignment_provider.dart';
import '../../models/assignment_model.dart';
import '../../widgets/custom_button.dart';
import '../../animations/fade_transition.dart';

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _deadlineController = TextEditingController();
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _deadlineController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _selectDeadline(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (time != null) {
        final deadline = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );
        _deadlineController.text = deadline.toIso8601String();
      }
    }
  }

  void _createAssignment() {
    if (_formKey.currentState!.validate()) {
      final assignment = Assignment(
        id: const Uuid().v4(),
        title: _titleController.text,
        description: _descriptionController.text,
        dueDate: DateTime.parse(_deadlineController.text),
        courseId: 'COURSE_ID_HERE', // ✅ Replace with real courseId
        maxScore: 100, // Default max score
        fileRequirements: [],
        allowedFileTypes: ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
        maxFileSize: 10485760, // 10MB
        isPublished: false,
        isArchived: false,
        hasSubmissions: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      context
          .read<AssignmentProvider>()
          .createAssignment(
            assignment.courseId,
            assignment.title,
            assignment.description,
            '', // instructions - can extend later
            assignment.dueDate,
            assignment.maxScore,
            assignment.fileRequirements,
          )
          .then((_) {
        Navigator.pop(context);
      }).catchError((_) {
        _shakeController.forward(from: 0);
      });
    } else {
      _shakeController.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AssignmentProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Create Assignment')),
      body: FadeTransitionAnimation(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    10 *
                        (1 - _shakeController.value) *
                        sin(2 * pi * _shakeController.value * 4),
                    0,
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        label: 'Assignment title input',
                        child: TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Title',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Title is required'
                              : null,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        label: 'Assignment description input',
                        child: TextFormField(
                          controller: _descriptionController,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        label: 'Assignment deadline input',
                        child: TextFormField(
                          controller: _deadlineController,
                          decoration: const InputDecoration(
                            labelText: 'Deadline',
                            border: OutlineInputBorder(),
                          ),
                          readOnly: true,
                          onTap: () => _selectDeadline(context),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Deadline is required'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (provider.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Semantics(
                            label: 'Error: ${provider.error}',
                            child: Text(
                              provider.error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      CustomButton(
                        onPressed: _createAssignment,
                        child: provider.isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text('Create Assignment'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
