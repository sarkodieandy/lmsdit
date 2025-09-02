import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart'; // Added for Share
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class CourseDetailsScreen extends StatelessWidget {
  final String courseId;

  const CourseDetailsScreen({
    super.key,
    required this.courseId,
  });

  @override
  Widget build(BuildContext context) {
    // Mock data - replace with actual data from your provider/service
    final course = {
      'id': courseId,
      'code': 'CS101',
      'name': 'Introduction to Computer Science',
      'description':
          'A comprehensive introduction to the fundamental concepts of computer science, including programming, algorithms, and data structures.',
      'instructor': 'Dr. John Smith',
      'credits': 3,
      'duration': '16 weeks',
      'schedule': 'Mon, Wed, Fri 10:00 AM - 11:30 AM',
      'room': 'Room 201, Computer Science Building',
      'enrollment': 45,
      'capacity': 50,
    };

    final assignments = [
      {
        'id': '1',
        'title': 'Programming Assignment 1',
        'dueDate': '2024-01-20',
        'status': 'active',
        'maxScore': 100,
      },
      {
        'id': '2',
        'title': 'Midterm Exam',
        'dueDate': '2024-02-15',
        'status': 'upcoming',
        'maxScore': 150,
      },
      {
        'id': '3',
        'title': 'Final Project',
        'dueDate': '2024-04-30',
        'status': 'upcoming',
        'maxScore': 200,
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: Text(
          course['code'] as String,
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            try {
              // Navigate back to the appropriate dashboard based on user role
              final auth = context.read<AuthProvider>();
              print('🔍 [CourseDetails] User role: ${auth.userRole}');
              print('🔍 [CourseDetails] Is logged in: ${auth.isLoggedIn}');
              print('🔍 [CourseDetails] User ID: ${auth.userId}');

              if (auth.userRole == 'lecturer') {
                print('🔄 [CourseDetails] Navigating to lecturer dashboard');
                context.go('/lecturer-dashboard');
              } else if (auth.userRole == 'student') {
                print('🔄 [CourseDetails] Navigating to student dashboard');
                context.go('/student-dashboard');
              } else {
                // Fallback to lecturer dashboard if role is not determined
                print(
                    '🔄 [CourseDetails] Role not determined, fallback to lecturer dashboard');
                context.go('/lecturer-dashboard');
              }
            } catch (e) {
              // If there's an error, try to go back to lecturer dashboard as fallback
              print('❌ [CourseDetails] Navigation error: $e');
              context.go('/lecturer-dashboard');
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border, color: Colors.white),
            onPressed: () {
              _toggleBookmark(context);
            },
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () {
              _shareCourse(context, course);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Course Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course['name'] as String,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    course['description'] as String,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildCourseInfo(
                          'Instructor',
                          course['instructor'] as String,
                          Icons.person,
                        ),
                      ),
                      Expanded(
                        child: _buildCourseInfo(
                          'Credits',
                          '${course['credits']}',
                          Icons.school,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildCourseInfo(
                          'Duration',
                          course['duration'] as String,
                          Icons.schedule,
                        ),
                      ),
                      Expanded(
                        child: _buildCourseInfo(
                          'Enrollment',
                          '${course['enrollment']}/${course['capacity']}',
                          Icons.people,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Schedule Information
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Schedule',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildScheduleItem(
                    Icons.access_time,
                    'Time',
                    course['schedule'] as String,
                  ),
                  const SizedBox(height: 12),
                  _buildScheduleItem(
                    Icons.location_on,
                    'Location',
                    course['room'] as String,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Assignments Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Assignments',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Navigate to appropriate assignments screen based on user role
                          final auth = context.read<AuthProvider>();
                          if (auth.userRole == 'lecturer') {
                            context.go('/lecturer-assignments');
                          } else {
                            context.go('/assignments');
                          }
                        },
                        child: const Text(
                          'View All',
                          style: TextStyle(color: Colors.orange),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...assignments
                      .map((assignment) => _buildAssignmentItem(assignment)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      context.go('/course/$courseId/materials');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Course Materials',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      // Navigate to appropriate chat screen based on user role
                      final auth = context.read<AuthProvider>();
                      if (auth.userRole == 'lecturer') {
                        context.go('/chat-conversations');
                      } else {
                        context.go('/chat');
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.orange),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Course Chat',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseInfo(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.orange, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAssignmentItem(Map<String, dynamic> assignment) {
    final dueDate = DateTime.tryParse(assignment['dueDate'] as String);
    final daysLeft = dueDate?.difference(DateTime.now()).inDays;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF25303F),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assignment['title'] as String,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Due: ${assignment['dueDate']}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                if (daysLeft != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    daysLeft > 0 ? '$daysLeft days left' : 'Overdue',
                    style: TextStyle(
                      color: daysLeft > 0 ? Colors.orange : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${assignment['maxScore']} pts',
                style: const TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(assignment['status']).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  assignment['status'] as String,
                  style: TextStyle(
                    color: _getStatusColor(assignment['status']),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'active':
        return Colors.orange;
      case 'upcoming':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _toggleBookmark(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Course bookmarked!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareCourse(
      BuildContext context, Map<String, dynamic> course) async {
    final Uri uri = Uri.parse('https://example.com/course/${course['id']}');
    final String subject = 'Check out this course: ${course['name']}';
    final String body =
        '${course['name']}\n\nCode: ${course['code']}\n\nDescription: ${course['description']}\n\nSchedule: ${course['schedule']}\n\nRoom: ${course['room']}\n\nEnrollment: ${course['enrollment']}/${course['capacity']}\n\n${uri.toString()}';

    try {
      await Clipboard.setData(ClipboardData(text: body));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Course details copied to clipboard!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Handle error if sharing fails
      print('Error sharing course: $e');
    }
  }
}
