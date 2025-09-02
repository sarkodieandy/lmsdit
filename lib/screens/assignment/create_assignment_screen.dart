// lib/screens/assignment/create_assignment_screen.dart
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/course_provider.dart';
import '../../models/assignment_model.dart';
import '../../models/course_model.dart';

import '../../animations/fade_transition.dart';
import '../../providers/auth_provider.dart';

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _deadlineController = TextEditingController();
  final _maxScoreController = TextEditingController();
  final _instructionsController = TextEditingController();
  String? _selectedCourseId;
  List<Course> _lecturerCourses = [];
  bool _isSubmitting = false;

  // PDF upload state
  final List<File> _selectedPDFs = [];
  final bool _isUploadingPDF = false;
  final List<String> _uploadedPDFUrls = [];

  late AnimationController _shakeController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _maxScoreController.text = '100';
    _instructionsController.text =
        'Submit your assignment in the required format.';

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    ));

    // Use addPostFrameCallback to avoid calling setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLecturerCourses();
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _deadlineController.dispose();
    _maxScoreController.dispose();
    _instructionsController.dispose();
    _shakeController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadLecturerCourses() async {
    setState(() => _isSubmitting = true);
    try {
      final auth = context.read<AuthProvider>();
      final userId = auth.userId;

      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User session expired. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      print(
          '🔄 [CreateAssignmentScreen] Loading courses for lecturer: $userId');
      await context.read<CourseProvider>().fetchLecturerCourses(userId);
      final courses = context.read<CourseProvider>().courses;

      if (mounted) {
        setState(() {
          _lecturerCourses = courses;
          if (_lecturerCourses.isNotEmpty) {
            _selectedCourseId = _lecturerCourses.first.id;
          }
          _isSubmitting = false;
        });
      }
    } catch (e) {
      print('❌ [CreateAssignmentScreen] Error loading lecturer courses: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load courses: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDeadline(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.orange,
              onPrimary: Colors.white,
              surface: Color(0xFF19232F),
              onSurface: Colors.white,
            ),
            dialogTheme:
                DialogThemeData(backgroundColor: const Color(0xFF19232F)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.dark(
                primary: Colors.orange,
                onPrimary: Colors.white,
                surface: Color(0xFF19232F),
                onSurface: Colors.white,
              ),
              dialogTheme:
                  DialogThemeData(backgroundColor: const Color(0xFF19232F)),
            ),
            child: child!,
          );
        },
      );
      if (time != null) {
        final deadline = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );
        setState(() {
          _deadlineController.text = _formatDeadline(deadline);
        });
      }
    }
  }

  String _formatDeadline(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);

    if (difference.inDays == 0) {
      return 'Today at ${deadline.hour.toString().padLeft(2, '0')}:${deadline.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Tomorrow at ${deadline.hour.toString().padLeft(2, '0')}:${deadline.minute.toString().padLeft(2, '0')}';
    } else {
      return '${deadline.day}/${deadline.month}/${deadline.year} at ${deadline.hour.toString().padLeft(2, '0')}:${deadline.minute.toString().padLeft(2, '0')}';
    }
  }

  DateTime? _parseDeadline(String deadlineText) {
    try {
      if (deadlineText.startsWith('Today')) {
        final time = deadlineText.split(' at ')[1];
        final [hour, minute] = time.split(':').map(int.parse).toList();
        final now = DateTime.now();
        return DateTime(now.year, now.month, now.day, hour, minute);
      } else if (deadlineText.startsWith('Tomorrow')) {
        final time = deadlineText.split(' at ')[1];
        final [hour, minute] = time.split(':').map(int.parse).toList();
        final tomorrow = DateTime.now().add(const Duration(days: 1));
        return DateTime(
            tomorrow.year, tomorrow.month, tomorrow.day, hour, minute);
      } else {
        final parts = deadlineText.split(' at ');
        final dateParts = parts[0].split('/');
        final timeParts = parts[1].split(':');
        return DateTime(
          int.parse(dateParts[2]),
          int.parse(dateParts[1]),
          int.parse(dateParts[0]),
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
        );
      }
    } catch (e) {
      return null;
    }
  }

  void _createAssignment() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedCourseId == null) {
        _showErrorSnackBar('Please select a course');
        _shakeController.forward(from: 0);
        return;
      }

      final deadline = _parseDeadline(_deadlineController.text);
      if (deadline == null) {
        _showErrorSnackBar('Invalid deadline format');
        _shakeController.forward(from: 0);
        return;
      }

      setState(() => _isSubmitting = true);

      try {
        final assignment = Assignment(
          id: const Uuid().v4(),
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          instructions: _instructionsController.text.trim(),
          dueDate: deadline,
          courseId: _selectedCourseId!,
          maxScore: int.tryParse(_maxScoreController.text) ?? 100,
          fileRequirements: [],
          allowedFileTypes: ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
          maxFileSize: 10485760, // 10MB
          isPublished: true,
          isArchived: false,
          hasSubmissions: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        print('📝 [CreateAssignment] Creating assignment: ${assignment.title}');
        print('📝 [CreateAssignment] Assignment data: ${assignment.toJson()}');

        await context.read<AssignmentProvider>().createAssignment(
              assignment.courseId,
              assignment.title,
              assignment.description,
              assignment.instructions!,
              assignment.dueDate,
              assignment.maxScore,
              assignment.fileRequirements,
            );

        print('✅ [CreateAssignment] Assignment created successfully');

        _showSuccessSnackBar('Assignment created successfully!');

        // Refresh the assignment provider to ensure UI updates
        if (mounted) {
          final auth = context.read<AuthProvider>();
          final userId = auth.userId;
          if (userId != null) {
            await context
                .read<AssignmentProvider>()
                .fetchLecturerAssignments(userId);
          }
        }

        // Wait a moment for the UI to update, then navigate back
        if (mounted) {
          await Future.delayed(const Duration(milliseconds: 1500));

          final auth = context.read<AuthProvider>();
          if (auth.userRole == 'lecturer') {
            context.go('/lecturer-assignments');
          } else if (auth.userRole == 'student') {
            context.go('/assignments');
          } else {
            // Fallback to lecturer assignments
            context.go('/lecturer-assignments');
          }
        }
      } catch (error) {
        print('Error creating assignment: $error');
        _showErrorSnackBar('Failed to create assignment: $error');
        _shakeController.forward(from: 0);
      } finally {
        if (mounted) {
          setState(() => _isSubmitting = false);
        }
      }
    } else {
      _shakeController.forward(from: 0);
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AssignmentProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          'Create Assignment',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ),
          onPressed: () {
            // Navigate back based on user role
            final auth = context.read<AuthProvider>();
            if (auth.userRole == 'lecturer') {
              context.go('/lecturer-assignments');
            } else if (auth.userRole == 'student') {
              context.go('/assignments');
            } else {
              // Fallback to lecturer assignments
              context.go('/lecturer-assignments');
            }
          },
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: const Text(
              'New',
              style: TextStyle(
                color: Colors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: FadeTransitionAnimation(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Section
                          _buildHeaderSection(),
                          const SizedBox(height: 32),

                          // Form Fields
                          _buildFormFields(),
                          const SizedBox(height: 32),

                          // Submit Button
                          _buildSubmitButton(provider),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.orange.withOpacity(0.1),
            Colors.orange.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.assignment_add,
              color: Colors.orange,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create New Assignment',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up a new assignment for your students with clear instructions and deadlines.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      children: [
        // Title Field
        _buildFormField(
          controller: _titleController,
          label: 'Assignment Title',
          hint: 'Enter a clear and descriptive title',
          icon: Icons.title,
          validator: (value) =>
              value == null || value.isEmpty ? 'Title is required' : null,
        ),
        const SizedBox(height: 24),

        // Description Field
        _buildFormField(
          controller: _descriptionController,
          label: 'Description',
          hint: 'Provide a detailed description of the assignment',
          icon: Icons.description,
          maxLines: 4,
        ),
        const SizedBox(height: 24),

        // Instructions Field
        _buildFormField(
          controller: _instructionsController,
          label: 'Instructions for Students',
          hint: 'Clear instructions on how to complete the assignment',
          icon: Icons.assignment,
          maxLines: 3,
        ),
        const SizedBox(height: 24),

        // PDF Upload Section
        _buildPDFUploadSection(),
        const SizedBox(height: 24),

        // Course Selection
        _buildCourseDropdown(),
        const SizedBox(height: 24),

        // Deadline and Max Score Row
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                controller: _deadlineController,
                label: 'Due Date & Time',
                hint: 'Select deadline',
                icon: Icons.schedule,
                readOnly: true,
                onTap: () => _selectDeadline(context),
                validator: (value) => value == null || value.isEmpty
                    ? 'Deadline is required'
                    : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildFormField(
                controller: _maxScoreController,
                label: 'Maximum Score',
                hint: '100',
                icon: Icons.grade,
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty
                    ? 'Max score is required'
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    bool readOnly = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onTap: onTap,
          validator: validator,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 16,
            ),
            filled: true,
            fillColor: const Color(0xFF19232F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.1),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Colors.orange,
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Colors.red,
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            suffixIcon: readOnly
                ? const Icon(
                    Icons.calendar_today,
                    color: Colors.orange,
                  )
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildPDFUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.attachment, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            const Text(
              'File Attachments (Optional)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.upload_file, color: Colors.orange),
                title: const Text(
                  'Click to add files',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                subtitle: const Text(
                  'PDF, DOC, DOCX, TXT, ZIP, RAR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                onTap: () async {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.any,
                    allowMultiple: true,
                  );

                  if (result != null) {
                    setState(() {
                      for (final pickedFile in result.files) {
                        if (pickedFile.path != null) {
                          final file = File(pickedFile.path!);
                          if (!_selectedPDFs.contains(file)) {
                            _selectedPDFs.add(file);
                          }
                        }
                      }
                    });
                  }
                },
              ),
              if (_selectedPDFs.isNotEmpty)
                ..._selectedPDFs.map((file) {
                  return ListTile(
                    leading: Icon(Icons.file_present, color: Colors.orange),
                    title: Text(
                      file.path.split('/').last,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: FutureBuilder<int>(
                      future: file.length(),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          final sizeInKB =
                              (snapshot.data! / 1024).toStringAsFixed(2);
                          return Text(
                            '$sizeInKB KB',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          );
                        }
                        return const Text(
                          'Calculating size...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        );
                      },
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () {
                        setState(() {
                          _selectedPDFs.remove(file);
                        });
                      },
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCourseDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.school, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Select Course',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_isSubmitting && _lecturerCourses.isEmpty)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  color: Colors.orange,
                  strokeWidth: 2,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: _isSubmitting && _lecturerCourses.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(20),
                  child: const Center(
                    child: Text(
                      'Loading courses...',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ),
                )
              : DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                  initialValue: _selectedCourseId,
                  items: _lecturerCourses.map((course) {
                    return DropdownMenuItem(
                      value: course.id,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              course.code.isNotEmpty ? course.code : 'N/A',
                              style: const TextStyle(
                                color: Colors.orange,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              course.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCourseId = value;
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Please select a course' : null,
                  dropdownColor: const Color(0xFF19232F),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.orange,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(AssignmentProvider provider) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.orange, Colors.deepOrange],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _createAssignment,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isSubmitting
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Creating Assignment...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.assignment_add,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Create Assignment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
