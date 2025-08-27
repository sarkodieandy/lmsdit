// lib/screens/dashboard/student_dashboard_screen.dart
import 'package:flutter/material.dart';
// import 'package:myapp/providers/FileProvider.dart';
import 'package:myapp/providers/NotificationProvider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/supabase_service.dart';

import '../../providers/auth_provider.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/grade_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/assignment_model.dart';
// import '../../models/grade_model.dart';
import '../../models/user_model.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  double _overallProgress = 0.68;
  int _attendance = 92;
  int _creditsEarned = 54;
  int _creditsTotal = 72;
  int _streak = 7;
  double _gpa = 3.7;
  int _coursesInProgress = 5;
  int _assignmentsDueSoon = 2;

  // Supabase-backed data
  List<Map<String, dynamic>> _enrolledCourses = [];
  List<Map<String, dynamic>> _recentAssignmentsFeed = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().userId;
      if (userId != null) {
        context.read<AssignmentProvider>().fetchAssignments(userId);
        context.read<GradeProvider>().fetchGrades(userId);
        context.read<NotificationProvider>().fetchNotifications(userId);
        context.read<ChatProvider>().connectToNotifications(userId);
        _loadDashboardData(userId);
      }
    });
  }

  Future<void> _loadDashboardData(String userId) async {
    try {
      // Load academic stats
      final statsData = await SupabaseService.getAcademicStats(userId);

      // Load enrolled courses
      final courses = await SupabaseService.getEnrolledCourses(userId);

      // Load recent assignments feed (max 5)
      final recent = await SupabaseService.getStudentAssignments(userId);
      final recentLimited = recent.take(5).toList();

      setState(() {
        if (statsData != null) {
          _overallProgress = (statsData['overall_progress'] ?? 0.68).toDouble();
          _attendance = statsData['attendance'] ?? 92;
          _creditsEarned = statsData['credits_earned'] ?? 54;
          _creditsTotal = statsData['credits_total'] ?? 72;
          _streak = statsData['streak'] ?? 7;
          _gpa = (statsData['gpa'] ?? 3.7).toDouble();
          _coursesInProgress = statsData['courses_in_progress'] ?? 5;
          _assignmentsDueSoon = statsData['assignments_due_soon'] ?? 2;
        }
        _enrolledCourses = courses;
        _recentAssignmentsFeed = recentLimited;
      });
    } catch (e) {
      print('Error loading dashboard data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final assignments = context.watch<AssignmentProvider>().assignments;
    final notifications = context.watch<NotificationProvider>().notifications;
    final isLoading = context.watch<AssignmentProvider>().isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          "Student Dashboard",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Badge(
              label: Text(notifications.length.toString()),
              child: const Icon(Icons.notifications, color: Colors.white),
            ),
            onPressed: () => context.go('/notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              context.read<AuthProvider>().logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with profile, role badge and menu
                  _buildHeader(auth),
                  const SizedBox(height: 16),

                  // Quick Stats
                  _buildQuickStats(assignments),
                  const SizedBox(height: 24),

                  // Enrolled Courses
                  _buildCoursesSection(),
                  const SizedBox(height: 24),

                  // Recent Activities (Assignments feed)
                  _buildRecentActivities(assignments),
                  const SizedBox(height: 24),

                  // Keep existing sections
                  _buildProgressOverview(),
                  const SizedBox(height: 24),
                  _buildLectureDashboard(),
                  const SizedBox(height: 24),
                  _buildQuickActions(),
                  const SizedBox(height: 24),
                  _buildChatSection(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF19232F),
        selectedItemColor: Colors.orange,
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 1:
              context.go('/assignments');
              break;
            case 2:
              context.go('/chat');
              break;
            case 3:
              context.go('/profile');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: "Assignments",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: "Chat"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }

  Widget _buildAcademicSnapshot(User? user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage: const NetworkImage(
                  "https://i.pravatar.cc/150?img=32",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hi, ${user?.email?.split('@').first ?? 'Student'}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Here's your academic snapshot.",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  // TODO: Implement focus mode
                },
                child: const Text(
                  "Focus Mode",
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildMetricCard("$_gpa", "GPA"),
              _buildMetricCard("$_coursesInProgress", "In Progress"),
              _buildMetricCard("$_assignmentsDueSoon", "Due Soon"),
            ],
          ),
        ],
      ),
    );
  }

  // Header with avatar, name, role badge and menu
  Widget _buildHeader(AuthProvider auth) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=32'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                auth.user?.name ?? auth.user?.email ?? 'Student',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Student',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          color: const Color(0xFF19232F),
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: (value) {
            switch (value) {
              case 'profile':
                context.go('/profile');
                break;
              case 'settings':
                // TODO: Add settings route
                break;
              case 'logout':
                context.read<AuthProvider>().logout();
                context.go('/login');
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'profile',
              child: Text(
                'View Profile',
                style: TextStyle(color: Colors.white),
              ),
            ),
            PopupMenuItem(
              value: 'settings',
              child: Text('Settings', style: TextStyle(color: Colors.white)),
            ),
            PopupMenuDivider(),
            PopupMenuItem(
              value: 'logout',
              child: Text('Logout', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ],
    );
  }

  // Quick stats row
  Widget _buildQuickStats(List<Assignment> assignments) {
    final pending = assignments.where((a) => !a.hasSubmissions).length;
    final completed = assignments.where((a) => a.hasSubmissions).length;
    final enrolled = _enrolledCourses.length;
    return Row(
      children: [
        _statTile(enrolled.toString(), 'Enrolled Courses'),
        _statTile(pending.toString(), 'Pending Assignments'),
        _statTile(completed.toString(), 'Completed Tasks'),
      ],
    );
  }

  Widget _statTile(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Enrolled courses grid/list
  Widget _buildCoursesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enrolled Courses',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (_enrolledCourses.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'No courses found',
              style: TextStyle(color: Colors.white.withOpacity(0.7)),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _enrolledCourses.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.3,
            ),
            itemBuilder: (context, index) {
              final c = _enrolledCourses[index];
              return GestureDetector(
                onTap: () {
                  context.go('/course/${c['id']}');
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19232F),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (c['code'] ?? '').toString(),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (c['name'] ?? 'Course').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (c['description'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  // Recent Activities section (uses provider data for submission, supabase for list)
  Widget _buildRecentActivities(List<Assignment> providerAssignments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activities',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (_recentAssignmentsFeed.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'No recent assignments',
              style: TextStyle(color: Colors.white.withOpacity(0.7)),
            ),
          )
        else
          Column(
            children: _recentAssignmentsFeed.map((a) {
              final title = (a['title'] ?? 'Assignment') as String;
              final deadlineStr = a['deadline'] as String?;
              final deadline =
                  deadlineStr != null ? DateTime.tryParse(deadlineStr) : null;
              final daysLeft = deadline != null
                  ? deadline.difference(DateTime.now()).inDays
                  : null;
              final status = (a['status'] ??
                      (deadline != null && deadline.isBefore(DateTime.now())
                          ? 'Overdue'
                          : 'Active'))
                  .toString();
              final maxScore = a['max_score'];
              final assignmentId = a['id'];

              // find provider model to allow submission via provider API
              final match = providerAssignments
                  .where((x) => x.id == assignmentId)
                  .toList();

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF19232F),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            deadline != null
                                ? (daysLeft == null
                                    ? 'Due date set'
                                    : daysLeft == 0
                                        ? 'Due today'
                                        : daysLeft > 0
                                            ? '${daysLeft}d left'
                                            : 'Overdue')
                                : 'No due date',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Status: $status  •  Max: ${maxScore ?? '-'}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        if (match.isEmpty) {
                          // fallback: navigate to assignments page
                          context.go('/assignments');
                          return;
                        }
                        final result = await FilePicker.platform.pickFiles();
                        if (result != null &&
                            result.files.single.path != null) {
                          await context
                              .read<AssignmentProvider>()
                              .uploadSubmission(
                                assignmentId.toString(),
                                result.files.single.path!,
                              );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Submission uploaded'),
                            ),
                          );
                        }
                      },
                      child: const Text('Submit'),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildMetricCard(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF25303F),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Progress Overview",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/gradebook'),
              child: const Text(
                "View Gradebook",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Overall Course Completion",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "Average across enrolled courses",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: _overallProgress,
                      backgroundColor: const Color(0xFF25303F),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.green,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "${(_overallProgress * 100).toInt()}%",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildMetricCard("$_attendance%", "Attendance"),
                  _buildMetricCard("$_creditsEarned/$_creditsTotal", "Credits"),
                  _buildMetricCard("$_streak days", "Streak"),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingSection(List<Assignment> assignments) {
    final upcomingAssignments = assignments
        .where((a) => a.dueDate.isAfter(DateTime.now()))
        .take(2)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Upcoming",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/calendar'),
              child: const Text(
                "See Calendar",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (upcomingAssignments.isEmpty) ...[
          _buildUpcomingCard(
            "Essay: Climate Policy Review",
            "ENG 102 • 1,200 words • 45% complete",
            "Due Tomorrow",
            0.45,
            "Continue",
          ),
          const SizedBox(height: 8),
          _buildUpcomingCard(
            "Quiz: Series & Convergence",
            "MATH 140 • 20% complete",
            "Fri, 10 AM",
            0.20,
            "Review",
          ),
        ] else ...[
          ...upcomingAssignments.map((assignment) {
            final daysUntilDue =
                assignment.dueDate.difference(DateTime.now()).inDays;
            final progress = assignment.hasSubmissions ? 1.0 : 0.0;
            final dueText = daysUntilDue == 0
                ? "Due Today"
                : daysUntilDue == 1
                    ? "Due Tomorrow"
                    : "Due in $daysUntilDue days";

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildUpcomingCard(
                assignment.title,
                "Course • ${assignment.hasSubmissions ? 'Submitted' : 'Not submitted'}",
                dueText,
                progress,
                assignment.hasSubmissions ? "View" : "Continue",
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildUpcomingCard(
    String title,
    String subtitle,
    String dueText,
    double progress,
    String buttonText,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              dueText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: const Color(0xFF25303F),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () {
              // TODO: Navigate to assignment details
            },
            child: Text(
              buttonText,
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLectureDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Lecture Dashboard",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/lectures'),
              child: const Text(
                "Open",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildLectureItem(
                "Today: Data Structures",
                "CS 201 • 2:00-3:30 PM • Lab 4B",
                "Join",
                Icons.video_call,
              ),
              const Divider(color: Color(0xFF25303F), height: 24),
              _buildLectureItem(
                "Lecture Notes: Week 5",
                "Uploaded by Prof. Lee • 12 files",
                "View",
                Icons.description,
              ),
              const Divider(color: Color(0xFF25303F), height: 24),
              _buildLectureItem(
                "Recordings",
                "3 new since last visit",
                "Play",
                Icons.play_circle,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLectureItem(
    String title,
    String subtitle,
    String buttonText,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, color: Colors.orange, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            // TODO: Implement lecture actions
          },
          child: Text(
            buttonText,
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Quick Actions",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                // TODO: Customize quick actions
              },
              child: const Text(
                "Customize",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildActionButton("Scan PDF", Icons.document_scanner),
            _buildActionButton("Submit", Icons.upload),
            _buildActionButton("Ask", Icons.question_answer),
            _buildActionButton("Plan", Icons.calendar_today),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.orange, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Chat with Lecturers",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/chat-conversations'),
              child: const Text(
                "View All",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF25303F)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.chat, color: Colors.orange, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Need Help?",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Chat with your lecturers for questions, feedback, or support",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => context.go('/chat-conversations'),
                icon: const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.orange,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
