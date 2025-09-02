// lib/screens/auth/signup_screen.dart
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';

import 'package:go_router/go_router.dart'; // ✅ GoRouter import

import '../../providers/auth_provider.dart';
import '../../animations/fade_transition.dart';
import '../../utils/validators.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();

  String _role = 'student'; // Default role
  File? _profileImage;
  bool _isImageLoading = false;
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
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    try {
      setState(() => _isImageLoading = true);

      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: false, // Don't load file data into memory
        withReadStream: false, // Don't create read stream
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.first;

        // Check if file path exists
        if (pickedFile.path != null && pickedFile.path!.isNotEmpty) {
          final file = File(pickedFile.path!);

          // Verify file exists and is readable
          if (await file.exists()) {
            setState(() {
              _profileImage = file;
              _isImageLoading = false;
            });

            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Profile image selected successfully!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          } else {
            throw Exception('Selected file does not exist');
          }
        } else {
          throw Exception('No file path received from file picker');
        }
      } else {
        setState(() => _isImageLoading = false);
        // User cancelled file selection
      }
    } catch (e) {
      setState(() => _isImageLoading = false);

      // Show detailed error message
      String errorMessage = 'Error picking image';
      if (e.toString().contains('permission')) {
        errorMessage = 'Permission denied. Please grant storage permission.';
      } else if (e.toString().contains('path')) {
        errorMessage = 'File path error. Please try again.';
      } else {
        errorMessage = 'Error: $e';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: () => _pickProfileImage(),
          ),
        ),
      );

      print('❌ [SignupScreen] Image picker error: $e');
    }
  }

  void _removeProfileImage() {
    setState(() {
      _profileImage = null;
    });
  }

  void _signup() {
    if (_formKey.currentState!.validate()) {
      // Debug information
      print('🔄 [SignupScreen] Starting signup process...');
      print('📝 [SignupScreen] Name: ${_nameController.text.trim()}');
      print('📧 [SignupScreen] Email: ${_emailController.text.trim()}');
      print('🔑 [SignupScreen] Role: $_role');
      print(
          '🖼️ [SignupScreen] Profile image: ${_profileImage?.path ?? 'None'}');

      final userData = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        'role': _role,
        'profileImage': _profileImage,
      };

      context.read<AuthProvider>().signup(userData).then((_) {
        final role = context.read<AuthProvider>().userRole;
        if (role == 'student') {
          context.go('/student-dashboard'); // ✅ GoRouter
        } else if (role == 'lecturer') {
          context.go('/lecturer-dashboard'); // ✅ GoRouter
        }
      }).catchError((error) {
        print('❌ [SignupScreen] Signup error: $error');
        _shakeController.forward(from: 0);

        // Show user-friendly error message
        String errorMessage = 'Signup failed. Please try again.';
        if (error.toString().contains('permission')) {
          errorMessage =
              'Permission denied. Please grant storage permission and try again.';
        } else if (error.toString().contains('network')) {
          errorMessage =
              'Network error. Please check your connection and try again.';
        } else if (error.toString().contains('storage')) {
          errorMessage = 'Storage service error. Please try again later.';
        } else if (error.toString().contains('email')) {
          errorMessage = 'Email already exists. Please use a different email.';
        } else if (error.toString().contains('password')) {
          errorMessage = 'Password error. Please check your password.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      });
    } else {
      _shakeController.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      body: FadeTransitionAnimation(
        child: Center(
          child: SingleChildScrollView(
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
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF19232F),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF25303F)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.school, color: Colors.white, size: 28),
                              SizedBox(width: 8),
                              Text(
                                'DIT Training Center',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Register',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Create your LMS account',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Profile Picture Section
                          Center(
                            child: Column(
                              children: [
                                Text(
                                  'Profile Picture (Optional)',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GestureDetector(
                                  onTap: _pickProfileImage,
                                  child: Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF25303F),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.orange,
                                        width: 3,
                                      ),
                                    ),
                                    child: _profileImage != null
                                        ? ClipOval(
                                            child: Image.file(
                                              _profileImage!,
                                              width: 100,
                                              height: 100,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                        : _isImageLoading
                                            ? const Center(
                                                child:
                                                    CircularProgressIndicator(
                                                  color: Colors.orange,
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons.camera_alt,
                                                    color: Colors.orange,
                                                    size: 32,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Add Photo',
                                                    style: TextStyle(
                                                      color: Colors.orange,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                  ),
                                ),
                                if (_profileImage != null) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      TextButton.icon(
                                        onPressed: _removeProfileImage,
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red, size: 16),
                                        label: const Text(
                                          'Remove',
                                          style: TextStyle(
                                              color: Colors.red, fontSize: 12),
                                        ),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          minimumSize: Size.zero,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      TextButton.icon(
                                        onPressed: () => setState(
                                            () => _profileImage = null),
                                        icon: const Icon(Icons.skip_next,
                                            color: Colors.orange, size: 16),
                                        label: const Text(
                                          'Skip',
                                          style: TextStyle(
                                              color: Colors.orange,
                                              fontSize: 12),
                                        ),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          minimumSize: Size.zero,
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: () =>
                                        setState(() => _profileImage = null),
                                    icon: const Icon(Icons.skip_next,
                                        color: Colors.orange, size: 16),
                                    label: const Text(
                                      'Skip for now',
                                      style: TextStyle(
                                          color: Colors.orange, fontSize: 12),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      minimumSize: Size.zero,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),

                          _darkField(
                            controller: _nameController,
                            label: 'Name',
                            icon: Icons.person_outline,
                            validator: (v) => v == null || v.isEmpty
                                ? 'Name is required'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          _darkField(
                            controller: _emailController,
                            label: 'Email',
                            icon: Icons.email_outlined,
                            validator: emailValidator,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          _darkField(
                            controller: _passwordController,
                            label: 'Password',
                            icon: Icons.lock_outline,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Password is required';
                              }
                              if (v.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                            obscure: true,
                          ),
                          const SizedBox(height: 12),
                          _darkField(
                            controller: _confirmPasswordController,
                            label: 'Confirm Password',
                            icon: Icons.lock_reset_outlined,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Please confirm your password';
                              }
                              if (v != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                            obscure: true,
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              _roleChipSignup('student', this),
                              const SizedBox(width: 8),
                              _roleChipSignup('lecturer', this),
                            ],
                          ),

                          if (auth.error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              auth.error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],

                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _signup,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: auth.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Sign Up'),
                            ),
                          ),

                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Remembered it? ',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              TextButton(
                                onPressed: () => context.go('/login'),
                                child: const Text('Return to login'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension StringExtension on String {
  String capitalize() =>
      isNotEmpty ? this[0].toUpperCase() + substring(1) : this;
}

Widget _roleChipSignup(String value, _SignupScreenState state) {
  final isSelected = state._role == value;
  return Expanded(
    child: GestureDetector(
      onTap: () => state.setState(() => state._role = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange : const Color(0xFF25303F),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Text(
          value.capitalize(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

// Reuse the dark field from login
Widget _darkField({
  required TextEditingController controller,
  required String label,
  required IconData icon,
  String? Function(String?)? validator,
  TextInputType? keyboardType,
  bool obscure = false,
  void Function(String)? onSubmitted,
}) {
  return TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    obscureText: obscure,
    onFieldSubmitted: onSubmitted,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
      prefixIcon: Icon(icon, color: Colors.white70),
      filled: true,
      fillColor: const Color(0xFF0E1621),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF25303F)),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.orange),
        borderRadius: BorderRadius.circular(12),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}
