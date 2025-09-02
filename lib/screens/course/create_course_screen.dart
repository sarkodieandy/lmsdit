import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/course_model.dart';
import 'package:uuid/uuid.dart';
import '../../services/course_service.dart'; // Added import for CourseService

class CreateCourseScreen extends StatefulWidget {
  const CreateCourseScreen({super.key});

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _creditsController = TextEditingController();
  final _durationController = TextEditingController();
  final _scheduleController = TextEditingController();
  final _roomController = TextEditingController();
  final _capacityController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _creditsController.dispose();
    _durationController.dispose();
    _scheduleController.dispose();
    _roomController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _createCourse() {
    if (_formKey.currentState!.validate()) {
      final auth = context.read<AuthProvider>();
      final userId = auth.userId;
      final userRole = auth.userRole;

      if (userId == null || userRole != 'lecturer') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Only lecturers can create courses"),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final course = Course(
        id: const Uuid().v4(),
        title: _nameController.text.trim(),
        code: _codeController.text.trim(),
        description: _descriptionController.text.trim(),
        lecturerId: userId,
        capacity: int.tryParse(_capacityController.text) ?? 50,
        credits: int.tryParse(_creditsController.text) ?? 3,
        duration: _durationController.text.trim(),
        schedule: _scheduleController.text.trim(),
        room: _roomController.text.trim(),
        isActive: true,
        isPublished: false,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 112)), // 16 weeks
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create course and show loading
      context.read<CourseProvider>().createCourse(course).then((_) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Course created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Navigate back to dashboard
        context.go('/lecturer-dashboard');
      }).catchError((error) {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create course: $error'),
            backgroundColor: Colors.red,
          ),
        );
      });
    }
  }

  void _testDatabaseConnection() async {
    try {
      final courseService = CourseService();
      await courseService.testConnection();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Database connection successful!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Database error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: 'View Setup',
            onPressed: () {
              // Defer dialog until after build is complete
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showDatabaseSetupDialog();
              });
            },
          ),
        ),
      );
    }
  }

  void _showDatabaseSetupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Database Setup Required'),
        content: const Text(
          'Your database is not properly set up. Please follow these steps:\n\n'
          '1. Go to your Supabase dashboard\n'
          '2. Navigate to SQL Editor\n'
          '3. Run the database_setup.sql script\n'
          '4. Or manually create the required tables\n\n'
          'See SUPABASE_DATABASE_SETUP.md for detailed instructions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          "Create New Course",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/lecturer-dashboard'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Course Information",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),

              // Course Code
              _buildTextField(
                controller: _codeController,
                label: "Course Code",
                hint: "e.g., CS101",
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter course code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Course Name
              _buildTextField(
                controller: _nameController,
                label: "Course Name",
                hint: "e.g., Introduction to Computer Science",
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter course name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              _buildTextField(
                controller: _descriptionController,
                label: "Description",
                hint: "Brief description of the course",
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter course description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Credits and Duration
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _creditsController,
                      label: "Credits",
                      hint: "3",
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _durationController,
                      label: "Duration",
                      hint: "16 weeks",
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Schedule and Room
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _scheduleController,
                      label: "Schedule",
                      hint: "Mon, Wed, Fri 10:00 AM",
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      controller: _roomController,
                      label: "Room",
                      hint: "Room 201",
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Capacity
              _buildTextField(
                controller: _capacityController,
                label: "Maximum Capacity",
                hint: "50",
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter maximum capacity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Create Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _createCourse,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Create Course",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Database test button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _testDatabaseConnection,
                  icon: const Icon(Icons.storage, color: Colors.blue),
                  label: const Text('Test Database Connection'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.withOpacity(0.1),
                    foregroundColor: Colors.blue,
                    side: BorderSide(color: Colors.blue.withOpacity(0.3)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
            filled: true,
            fillColor: const Color(0xFF19232F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF25303F)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF25303F)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.orange),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }
}
