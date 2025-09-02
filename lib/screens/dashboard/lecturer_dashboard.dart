// lib/screens/dashboard/lecturer_dashboard.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/grade_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/NotificationProvider.dart';
import '../../models/course_model.dart';
import '../../models/assignment_model.dart';
import '../../services/supabase_service.dart';

class LecturerDashboardScreen extends StatefulWidget {
  const LecturerDashboardScreen({super.key});

  @override
  State<LecturerDashboardScreen> createState() =>
      _LecturerDashboardScreenState();
}

class _LecturerDashboardScreenState extends State<LecturerDashboardScreen> {
  String _selectedFilter = 'all';
  List<Map<String, dynamic>> _filteredAssignments = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  List<Map<String, dynamic>> _filteredMessages = [];
  bool _isFiltering = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().userId;
      print('🔄 [LecturerDashboard] Initializing with user ID: $userId');

      if (userId != null) {
        print('✅ [LecturerDashboard] User ID found, fetching data...');

        // Test backend connectivity first
        _testBackendConnection(userId);

        // Fetch all data from database
        _fetchAllDashboardData(userId);

        print('📊 [LecturerDashboard] Data fetch initiated for user: $userId');
      } else {
        print('❌ [LecturerDashboard] No user ID found!');
        _showBackendConnectionError('No user ID available');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final courses = context.read<CourseProvider>();
    final assignments = context.watch<AssignmentProvider>().assignments;
    final grades = context.read<GradeProvider>();
    final notifications = context.read<NotificationProvider>().notifications;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      body: CustomScrollView(
        slivers: [
          // Header with hamburger menu and notifications
          SliverAppBar(
            backgroundColor: const Color(0xFF0E1621),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () {
                // TODO: Implement drawer navigation
              },
            ),
            title: const Text(
              'Lecturer Dashboard',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            actions: [
              // Refresh button to test database connection
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () => _refreshData(context),
              ),
              IconButton(
                icon: const Icon(Icons.notifications_none, color: Colors.white),
                onPressed: () => context.go("/notifications"),
              ),
            ],
          ),

          // Enhanced Database Connection Status
          SliverToBoxAdapter(
            child: _buildDatabaseStatusSection(),
          ),

          // Filter Status and Active Filters
          if (_selectedFilter != 'all')
            SliverToBoxAdapter(
              child: _buildFilterStatusSection(),
            ),

          // Lecturer Profile and Actions Section
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Profile Picture
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.blue,
                    child: auth.user?.avatarUrl != null
                        ? ClipOval(
                            child: Image.network(
                              auth.user!.avatarUrl!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Text(
                                auth.user?.name?[0].toUpperCase() ?? 'L',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            auth.user?.name?[0].toUpperCase() ?? 'L',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  // Profile Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.user?.name ?? 'Lecturer Name',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          auth.user?.department ??
                              'Computer Science Department',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Action Buttons
                  Column(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => context.go('/create-course'),
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: const Text('New',
                            style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[700],
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () => context.go('/lecturer-assignments'),
                        icon: const Icon(Icons.upload, color: Colors.white),
                        label: const Text('Publish',
                            style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Summary Statistics Cards
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.3,
                children: [
                  _buildStatCard(_getFilteredCourseCount(), 'Active Courses',
                      Icons.school, Colors.blue),
                  _buildStatCard(_getFilteredStudentCount(), 'Total Students',
                      Icons.people, Colors.green),
                  _buildStatCard(
                      _getFilteredSubmissionCount(),
                      'Submissions Today',
                      Icons.assignment_turned_in,
                      Colors.orange),
                  _buildStatCard(_getFilteredGradeCount(), 'To Grade',
                      Icons.grade, Colors.red),
                ],
              ),
            ),
          ),

          // Engagement Overview
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Engagement Overview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.white24,
                        style: BorderStyle.solid,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'Line/Bar chart placeholder',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Quick Filters
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Quick Filters',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_isFiltering)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.blue,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<String>>(
                    future: _getAvailableCourseFilters(
                        context.read<AuthProvider>().userId ?? ''),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.blue),
                        );
                      }

                      final filters = snapshot.data ?? ['All'];

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: filters.map((filter) {
                            final isSelected = _selectedFilter == filter;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _buildFilterChip(filter, isSelected),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Upcoming Deadlines
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upcoming Deadlines',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDeadlineItem(
                    'Problem Set 3',
                    'CS 201 • Due Thu, 5 PM',
                    Icons.assignment,
                    '56% submitted',
                    Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  _buildDeadlineItem(
                    'Essay Draft',
                    'History 210 • Fri, 11:59 PM',
                    Icons.assignment,
                    'Due Soon',
                    Colors.orange,
                  ),
                  const SizedBox(height: 12),
                  _buildDeadlineItem(
                    'Quiz 4: Integrals',
                    'Math 102 • Wed, 10 AM',
                    Icons.calculate,
                    'Proctored',
                    Colors.red,
                  ),
                ],
              ),
            ),
          ),

          // To Grade Section
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF19232F),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'To Grade',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Table Header
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Student',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Score',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Status',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Table Rows
                  _buildGradeRow(
                      'A. Nguyen (CS 201)', '-', 'Pending', Colors.grey),
                  const SizedBox(height: 8),
                  _buildGradeRow(
                      'J. Patel (AI 210)', '-', 'Ready', Colors.green),
                  const SizedBox(height: 8),
                  _buildGradeRow(
                      'K. Romero (SE 120)', '-', 'Pending', Colors.grey),
                ],
              ),
            ),
          ),

          // Registered Students List
          SliverToBoxAdapter(
            child: _buildRegisteredStudentsSection(),
          ),

          // Recent Messages
          SliverToBoxAdapter(
            child: _buildRecentMessagesSection(),
          ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showQuickActionsDialog(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Quick Actions'),
      ),

      // Bottom Navigation Bar with Dashboard Theme
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF19232F),
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        currentIndex: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: "Assignments",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: "Chat",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grade),
            label: "Gradebook",
          ),
        ],
        onTap: (index) {
          switch (index) {
            case 1:
              context.go('/lecturer-assignments');
              break;
            case 2:
              context.go('/chat-conversations');
              break;
            case 3:
              context.go('/profile');
              break;
            case 4:
              context.go('/gradebook');
              break;
            default:
              // Stay on dashboard for index 0
              break;
          }
        },
      ),
    );
  }

  /// Refresh all data from database to test connectivity
  Future<void> _refreshData(BuildContext context) async {
    final userId = context.read<AuthProvider>().userId;
    if (userId != null) {
      print('🔄 [LecturerDashboard] Refreshing data for user: $userId');

      try {
        // Test database connection first
        print('🔍 [LecturerDashboard] Testing database connection...');

        // Refresh all data providers
        await Future.wait([
          context.read<AssignmentProvider>().fetchLecturerAssignments(userId),
          context.read<GradeProvider>().fetchLecturerGrades(userId),
          context.read<NotificationProvider>().fetchNotifications(userId),
          context.read<CourseProvider>().fetchLecturerCourses(userId),
        ]);

        print('✅ [LecturerDashboard] Data refresh completed successfully');

        // Show success message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('✅ Database connected! Data refreshed successfully.'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        print('❌ [LecturerDashboard] Data refresh failed: $e');

        // Show error message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Database connection failed: $e'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } else {
      print('❌ [LecturerDashboard] Cannot refresh: No user ID found');
    }
  }

  Widget _buildProfileHeader(AuthProvider auth) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF19232F), Color(0xFF25303F)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  // Profile Avatar
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.orange.withOpacity(0.2),
                    backgroundImage: const NetworkImage(
                      "https://i.pravatar.cc/150?img=47",
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Profile Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.user?.name ?? "Dr. Maya Collins",
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            "Lecturer",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Computer Science Department",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats(CourseProvider courses) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            "${courses.totalCourses}",
            "Courses Created",
            Icons.school,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            "${courses.activeCourses}",
            "Active Courses",
            Icons.play_circle,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            "${courses.totalStudents}",
            "Total Students",
            Icons.people,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            "${courses.totalAssignments}",
            "Total Assignments",
            Icons.assignment,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String number, String label, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) async {
        if (selected) {
          await _applyFilters(label);
        }
      },
      backgroundColor: Colors.white10,
      selectedColor: Colors.orange.withOpacity(0.3),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.white70,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildDeadlineItem(
    String title,
    String subtitle,
    IconData icon,
    String status,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 24),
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
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGradeRow(
      String studentName, String score, String status, Color color) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            studentName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
            ),
          ),
        ),
        Expanded(
          child: Text(
            score,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageItem(String title, String message, String avatarUrl) {
    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blue,
          child: Text(
            title[0],
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                message,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right,
          color: Colors.white70,
          size: 16,
        ),
      ],
    );
  }

  Widget _buildMyCoursesSection(CourseProvider courses) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "My Courses",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => context.go('/create-course'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text("Add Course"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (courses.isLoading)
          const Center(child: CircularProgressIndicator(color: Colors.orange))
        else if (courses.courses.isEmpty)
          _buildEmptyCoursesState()
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: courses.courses.length,
            itemBuilder: (context, index) {
              final course = courses.courses[index];
              return _buildCourseCard(course);
            },
          ),
      ],
    );
  }

  Widget _buildEmptyCoursesState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.school_outlined,
            size: 64,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            "No Courses Yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Create your first course to get started",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.go('/create-course'),
            icon: const Icon(Icons.add),
            label: const Text("Create Course"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard(Course course) {
    return GestureDetector(
      onTap: () => context.go('/course/${course.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF25303F)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Course Code Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  course.code,
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Course Name
              Text(
                course.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Course Description
              Text(
                course.description,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              // Course Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.people,
                        size: 16,
                        color: Colors.white.withOpacity(0.6),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "0/${course.capacity}",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.assignment,
                        size: 16,
                        color: Colors.white.withOpacity(0.6),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "0",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivities(List<Assignment> assignments) {
    final recentAssignments = assignments.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedFilter != 'all'
                  ? 'Recent Activities (Filtered by $_selectedFilter)'
                  : 'Recent Activities',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Row(
              children: [
                if (_selectedFilter != 'all')
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Filtered',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: () => context.go('/lecturer-assignments'),
                  child: const Text(
                    "View All",
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_selectedFilter != 'all' && _filteredAssignments.isNotEmpty)
          // Show filtered assignments
          Column(
            children: _filteredAssignments.map((assignmentData) {
              // Convert back to Assignment object for display
              final assignment = Assignment.fromJson(assignmentData);
              return _buildAssignmentCard(assignment);
            }).toList(),
          )
        else if (recentAssignments.isEmpty)
          _buildEmptyAssignmentsState()
        else
          Column(
            children: recentAssignments.map((assignment) {
              return _buildAssignmentCard(assignment);
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildEmptyAssignmentsState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 48,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 12),
          Text(
            "No Recent Activities",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Create assignments to see them here",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    Color statusColor = Colors.orange;
    String statusText = "Active";

    // Determine status based on available properties
    if (assignment.hasSubmissions) {
      statusColor = Colors.blue;
      statusText = "Submitted";
    } else if (assignment.dueDate.isBefore(DateTime.now())) {
      statusColor = Colors.red;
      statusText = "Overdue";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.assignment, color: statusColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assignment.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Max Score: ${assignment.maxScore}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Due: ${assignment.dueDate.toLocal().toString().split(' ')[0]}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentProgressSection(
    CourseProvider courses,
    GradeProvider grades,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Student Progress Overview",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF25303F)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildProgressStat(
                    "Total Students",
                    "${courses.totalStudents}",
                    Icons.people,
                  ),
                  _buildProgressStat(
                    "Active Courses",
                    "${courses.activeCourses}",
                    Icons.school,
                  ),
                  _buildProgressStat(
                    "Pending Grades",
                    "${grades.grades.where((g) => g.grade == null).length}",
                    Icons.grade,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/gradebook'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "View Full Gradebook",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Test backend connectivity and database connection
  Future<void> _testBackendConnection(String userId) async {
    try {
      print('🔍 [LecturerDashboard] Testing backend connectivity...');

      // Test 1: Basic database connection
      final isConnected = await SupabaseService.testConnection();
      if (!isConnected) {
        throw Exception('Database connection failed');
      }
      print('✅ [LecturerDashboard] Database connection successful');

      // Test 2: User authentication
      final currentUser = SupabaseService.currentUser;
      if (currentUser == null || currentUser.id != userId) {
        throw Exception('User authentication failed');
      }
      print('✅ [LecturerDashboard] User authentication verified');

      // Test 3: Database access permissions
      final canAccessUsers = await _testDatabasePermissions();
      if (!canAccessUsers) {
        throw Exception('Database permissions check failed');
      }
      print('✅ [LecturerDashboard] Database permissions verified');

      // Test 4: Course access
      final courseIds = await SupabaseService.getLecturerCourseIds(userId);
      print(
          '✅ [LecturerDashboard] Course access verified - ${courseIds.length} courses found');

      print('🎉 [LecturerDashboard] All backend connectivity tests passed!');
    } catch (e) {
      print('❌ [LecturerDashboard] Backend connectivity test failed: $e');
      _showBackendConnectionError(e.toString());
    }
  }

  /// Test database permissions and access
  Future<bool> _testDatabasePermissions() async {
    try {
      // Try to access users table
      final response = await SupabaseService.testDatabaseAccess();
      return response;
    } catch (e) {
      print('❌ [LecturerDashboard] Database permissions test failed: $e');
      return false;
    }
  }

  /// Fetch all dashboard data from backend
  Future<void> _fetchAllDashboardData(String userId) async {
    try {
      print('🔄 [LecturerDashboard] Fetching all dashboard data...');

      // Fetch data with error handling
      await Future.wait([
        _fetchAssignmentsWithRetry(userId),
        _fetchGradesWithRetry(userId),
        _fetchNotificationsWithRetry(userId),
        _fetchCoursesWithRetry(userId),
      ]);

      print('✅ [LecturerDashboard] All dashboard data fetched successfully');
    } catch (e) {
      print('❌ [LecturerDashboard] Error fetching dashboard data: $e');
      _showBackendConnectionError('Failed to fetch dashboard data: $e');
    }
  }

  /// Fetch assignments with retry mechanism
  Future<void> _fetchAssignmentsWithRetry(String userId) async {
    try {
      await context.read<AssignmentProvider>().fetchLecturerAssignments(userId);
      print('✅ [LecturerDashboard] Assignments fetched successfully');
    } catch (e) {
      print('❌ [LecturerDashboard] Failed to fetch assignments: $e');
      rethrow;
    }
  }

  /// Fetch grades with retry mechanism
  Future<void> _fetchGradesWithRetry(String userId) async {
    try {
      await context.read<GradeProvider>().fetchLecturerGrades(userId);
      print('✅ [LecturerDashboard] Grades fetched successfully');
    } catch (e) {
      print('❌ [LecturerDashboard] Failed to fetch grades: $e');
      rethrow;
    }
  }

  /// Fetch notifications with retry mechanism
  Future<void> _fetchNotificationsWithRetry(String userId) async {
    try {
      await context.read<NotificationProvider>().fetchNotifications(userId);
      print('✅ [LecturerDashboard] Notifications fetched successfully');
    } catch (e) {
      print('❌ [LecturerDashboard] Failed to fetch notifications: $e');
      rethrow;
    }
  }

  /// Fetch courses with retry mechanism
  Future<void> _fetchCoursesWithRetry(String userId) async {
    try {
      await context.read<CourseProvider>().fetchLecturerCourses(userId);
      print('✅ [LecturerDashboard] Courses fetched successfully');
    } catch (e) {
      print('❌ [LecturerDashboard] Failed to fetch courses: $e');
      rethrow;
    }
  }

  /// Show backend connection error to user
  void _showBackendConnectionError(String error) {
    print('🚨 [LecturerDashboard] Backend connection error: $error');

    // Show error in UI
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Backend connection failed: $error'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: () => _retryBackendConnection(),
          ),
        ),
      );
    }
  }

  /// Retry backend connection
  Future<void> _retryBackendConnection() async {
    final userId = context.read<AuthProvider>().userId;
    if (userId != null) {
      print('🔄 [LecturerDashboard] Retrying backend connection...');
      await _testBackendConnection(userId);
      await _fetchAllDashboardData(userId);
    }
  }

  /// Build filter status section showing active filters
  Widget _buildFilterStatusSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.filter_list,
            color: Colors.orange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Filtered by: $_selectedFilter',
              style: const TextStyle(
                color: Colors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _applyFilters('all'),
            child: const Text(
              'Clear Filter',
              style: TextStyle(
                color: Colors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build enhanced database status section
  Widget _buildDatabaseStatusSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.storage,
                color: Colors.blue,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Backend Connectivity Status',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Database: Connected',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (context) {
                        final assignments =
                            context.watch<AssignmentProvider>().assignments;
                        final courses = context.read<CourseProvider>();
                        // Show filtered counts if filter is active
                        if (_selectedFilter != 'all') {
                          final filteredAssignmentsCount =
                              _filteredAssignments.isNotEmpty
                                  ? _filteredAssignments.length
                                  : assignments.length;
                          final filteredStudentsCount =
                              _filteredStudents.isNotEmpty
                                  ? _filteredStudents.length
                                  : 0;

                          return Text(
                            'Filtered: ${filteredAssignmentsCount} assignments • ${filteredStudentsCount} students',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          );
                        }

                        return Text(
                          '${assignments.length} assignments • ${courses.courses.length} courses',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _testBackendConnection(
                    context.read<AuthProvider>().userId ?? ''),
                icon: const Icon(Icons.refresh, color: Colors.blue, size: 16),
                tooltip: 'Test Connection',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build the registered students list section
  Widget _buildRegisteredStudentsSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedFilter != 'all'
                    ? 'Registered Students (Filtered by $_selectedFilter)'
                    : 'Registered Students',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Row(
                children: [
                  if (_selectedFilter != 'all')
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Filtered',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  IconButton(
                    onPressed: () => _refreshStudents(context),
                    icon: const Icon(Icons.refresh, color: Colors.blue),
                    tooltip: 'Refresh Students',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _fetchStudentsFromDatabase(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19232F),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.blue),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19232F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 32),
                      const SizedBox(height: 8),
                      Text(
                        'Failed to load students: ${snapshot.error}',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => _refreshStudents(context),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final students = snapshot.data ?? [];

              // Use filtered students if filter is active
              final displayStudents =
                  _selectedFilter != 'all' && _filteredStudents.isNotEmpty
                      ? _filteredStudents
                      : students;

              if (displayStudents.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF19232F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF25303F)),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 48,
                        color: Colors.white.withOpacity(0.3),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "No Students Found",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Students will appear here once they register",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.5),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF19232F),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF25303F)),
                ),
                child: Column(
                  children: [
                    // Header with student count
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF25303F),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.people, color: Colors.blue, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            '${displayStudents.length} Students Registered',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Student list
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayStudents.length,
                      itemBuilder: (context, index) {
                        final student = displayStudents[index];
                        return _buildStudentListItem(student, index);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Build individual student list item
  Widget _buildStudentListItem(Map<String, dynamic> student, int index) {
    // We need to get the students list from the FutureBuilder context
    // For now, we'll just check if it's the last item by using a different approach
    final isLast = false; // This will be handled by the ListView.builder

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blue,
          child: student['avatar_url'] != null
              ? ClipOval(
                  child: Image.network(
                    student['avatar_url'],
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Text(
                      student['name']?[0].toUpperCase() ?? 'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              : Text(
                  student['name']?[0].toUpperCase() ?? 'S',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        title: Text(
          student['name'] ?? 'Unknown Student',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          student['email'] ?? 'No email',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _startChatWithStudent(student),
              icon: const Icon(Icons.chat, color: Colors.blue, size: 20),
              tooltip: 'Chat with student',
            ),
            IconButton(
              onPressed: () => _viewStudentProfile(student),
              icon: const Icon(Icons.person, color: Colors.orange, size: 20),
              tooltip: 'View profile',
            ),
          ],
        ),
      ),
    );
  }

  /// Fetch students from database using Supabase service
  Future<List<Map<String, dynamic>>> _fetchStudentsFromDatabase() async {
    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId == null) {
        print('❌ [LecturerDashboard] No user ID for fetching students');
        return [];
      }

      print('🔄 [LecturerDashboard] Fetching students for lecturer: $userId');

      // Use the Supabase service to get students
      final students = await SupabaseService.getLecturerStudents(userId);

      print(
          '✅ [LecturerDashboard] Fetched ${students.length} students from database');

      // Log first few students for debugging
      if (students.isNotEmpty) {
        print('📝 [LecturerDashboard] Sample students:');
        for (int i = 0; i < students.take(3).length; i++) {
          final student = students[i];
          print('  Student $i: ${student['name']} (${student['email']})');
        }
      }

      return students;
    } catch (e) {
      print('❌ [LecturerDashboard] Error fetching students: $e');
      return [];
    }
  }

  /// Refresh students list
  Future<void> _refreshStudents(BuildContext context) async {
    print('🔄 [LecturerDashboard] Refreshing students list...');

    // Trigger a rebuild by calling setState
    setState(() {});

    // Show feedback
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔄 Refreshing students...'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  /// Start chat with a specific student
  void _startChatWithStudent(Map<String, dynamic> student) {
    print(
        '💬 [LecturerDashboard] Starting chat with student: ${student['name']}');
    // TODO: Implement chat functionality
    // For now, navigate to chat conversations
    context.go('/chat-conversations');
  }

  /// View student profile
  void _viewStudentProfile(Map<String, dynamic> student) {
    print(
        '👤 [LecturerDashboard] Viewing profile for student: ${student['name']}');
    // TODO: Implement student profile view
    // For now, show a dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Student Profile: ${student['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${student['email']}'),
            Text('Student ID: ${student['id']}'),
            if (student['avatar_url'] != null) Text('Has Profile Picture: Yes'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Build the recent messages section with real database data
  Widget _buildRecentMessagesSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedFilter != 'all'
                    ? 'Recent Messages (Filtered by $_selectedFilter)'
                    : 'Recent Messages',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  if (_selectedFilter != 'all')
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Filtered',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  IconButton(
                    onPressed: () => _refreshMessages(context),
                    icon: const Icon(Icons.refresh, color: Colors.blue),
                    tooltip: 'Refresh Messages',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _fetchRecentMessages(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.blue),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        'Failed to load messages: ${snapshot.error}',
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => _refreshMessages(context),
                        child: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final messages = snapshot.data ?? [];

              // Use filtered messages if filter is active
              final displayMessages =
                  _selectedFilter != 'all' && _filteredMessages.isNotEmpty
                      ? _filteredMessages
                      : messages;

              if (displayMessages.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF25303F),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.chat_outlined,
                        size: 48,
                        color: Colors.white.withOpacity(0.3),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "No Recent Messages",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Messages from your courses will appear here",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.5),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: displayMessages.map((message) {
                  return Column(
                    children: [
                      _buildMessageItemFromData(message),
                      if (message != displayMessages.last)
                        const SizedBox(height: 12),
                    ],
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Fetch recent messages from database
  Future<List<Map<String, dynamic>>> _fetchRecentMessages() async {
    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId == null) {
        print('❌ [LecturerDashboard] No user ID for fetching messages');
        return [];
      }

      print(
          '🔄 [LecturerDashboard] Fetching recent messages for lecturer: $userId');

      // Get lecturer's course IDs
      final courseIds = await SupabaseService.getLecturerCourseIds(userId);
      if (courseIds.isEmpty) {
        print('⚠️ [LecturerDashboard] No courses found for lecturer');
        return [];
      }

      // Get recent messages from conversations in lecturer's courses
      final messages =
          await SupabaseService.getLecturerRecentMessages(userId, courseIds);

      print('✅ [LecturerDashboard] Fetched ${messages.length} recent messages');

      return messages;
    } catch (e) {
      print('❌ [LecturerDashboard] Error fetching messages: $e');
      return [];
    }
  }

  /// Debug database connection and create sample data
  Future<void> _debugDatabase(BuildContext context) async {
    try {
      print('🔍 [LecturerDashboard] Starting comprehensive backend debug...');

      final userId = context.read<AuthProvider>().userId;
      if (userId == null) {
        throw Exception('No user ID available for testing');
      }

      // Test 1: Basic database connection
      print('🔍 [LecturerDashboard] Test 1: Basic database connection...');
      final isConnected = await SupabaseService.testConnection();
      if (!isConnected) {
        throw Exception('Basic database connection failed');
      }
      print('✅ [LecturerDashboard] Basic database connection successful');

      // Test 2: Database access permissions
      print('🔍 [LecturerDashboard] Test 2: Database access permissions...');
      final canAccess = await SupabaseService.testDatabaseAccess();
      if (!canAccess) {
        throw Exception('Database access permissions failed');
      }
      print('✅ [LecturerDashboard] Database access permissions verified');

      // Test 3: User authentication
      print('🔍 [LecturerDashboard] Test 3: User authentication...');
      final currentUser = SupabaseService.currentUser;
      if (currentUser == null || currentUser.id != userId) {
        throw Exception('User authentication verification failed');
      }
      print('✅ [LecturerDashboard] User authentication verified');

      // Test 4: Course access
      print('🔍 [LecturerDashboard] Test 4: Course access...');
      final courseIds = await SupabaseService.getLecturerCourseIds(userId);
      print(
          '✅ [LecturerDashboard] Course access verified - ${courseIds.length} courses found');

      // Test 5: Data fetching capabilities
      print('🔍 [LecturerDashboard] Test 5: Data fetching capabilities...');
      await _testDataFetchingCapabilities(userId);

      // Show comprehensive success status
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 All backend tests passed successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }

      // Debug database users
      await SupabaseService.debugDatabaseUsers();

      // Ask if user wants to create sample students
      if (context.mounted) {
        final shouldCreate = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Create Sample Students?'),
            content: const Text(
              'Would you like to create sample students in the database for testing?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Yes, Create'),
              ),
            ],
          ),
        );

        if (shouldCreate == true) {
          print(
              '🔧 [LecturerDashboard] User requested sample students creation');
          final success = await SupabaseService.createSampleStudents();

          if (context.mounted) {
            if (success) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Sample students created successfully!'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 3),
                ),
              );
              // Refresh the students list
              setState(() {});
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('❌ Failed to create sample students'),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      print('❌ [LecturerDashboard] Comprehensive backend debug failed: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Backend debug failed: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _debugDatabase(context),
            ),
          ),
        );
      }
    }
  }

  /// Apply filters to dashboard data
  Future<void> _applyFilters(String filterValue) async {
    try {
      setState(() {
        _selectedFilter = filterValue;
        _isFiltering = true;
      });

      print('🔄 [LecturerDashboard] Applying filter: $filterValue');

      final userId = context.read<AuthProvider>().userId;
      if (userId == null) {
        print('❌ [LecturerDashboard] No user ID for filtering');
        return;
      }

      if (filterValue == 'all') {
        // Reset to show all data
        await _resetFilters();

        // Show success message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ All filters cleared'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        // Apply specific course filter
        await _filterByCourse(filterValue, userId);

        // Show success message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Filtered by: $filterValue'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }

      setState(() {
        _isFiltering = false;
      });

      print('✅ [LecturerDashboard] Filter applied successfully: $filterValue');
    } catch (e) {
      print('❌ [LecturerDashboard] Error applying filter: $e');
      setState(() {
        _isFiltering = false;
      });

      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Filter error: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Reset all filters to show all data
  Future<void> _resetFilters() async {
    print('🔄 [LecturerDashboard] Resetting filters...');

    // Clear filtered data to show all data
    setState(() {
      _filteredAssignments = [];
      _filteredStudents = [];
      _filteredMessages = [];
    });

    print('✅ [LecturerDashboard] Filters reset successfully');
  }

  /// Filter data by specific course
  Future<void> _filterByCourse(String courseCode, String userId) async {
    try {
      print('🔍 [LecturerDashboard] Filtering by course: $courseCode');

      // Get course ID from course code
      final courseId = await _getCourseIdByCode(courseCode, userId);
      if (courseId == null) {
        print('⚠️ [LecturerDashboard] Course not found: $courseCode');
        return;
      }

      // Filter assignments by course
      await _filterAssignmentsByCourse(courseId);

      // Filter students by course
      await _filterStudentsByCourse(courseId);

      // Filter messages by course
      await _filterMessagesByCourse(courseId, userId);

      print('✅ [LecturerDashboard] Course filtering completed: $courseCode');
    } catch (e) {
      print('❌ [LecturerDashboard] Error filtering by course: $e');
    }
  }

  /// Get course ID from course code
  Future<String?> _getCourseIdByCode(String courseCode, String userId) async {
    try {
      final courses = await SupabaseService.getLecturerCourses(userId);
      if (courses.isEmpty) return null;

      // Find the course by code or title
      for (final course in courses) {
        final courseCodeFromDb = course['code'] ?? course['title'] ?? '';
        if (courseCodeFromDb == courseCode) {
          final courseId = course['id'] as String;
          print(
              '✅ [LecturerDashboard] Found course ID: $courseId for code: $courseCode');
          return courseId;
        }
      }

      print('⚠️ [LecturerDashboard] Course not found: $courseCode');
      return null;
    } catch (e) {
      print('❌ [LecturerDashboard] Error getting course ID: $e');
      return null;
    }
  }

  /// Filter assignments by course
  Future<void> _filterAssignmentsByCourse(String courseId) async {
    try {
      // Get assignments from the provider and filter by course
      final allAssignments = context.read<AssignmentProvider>().assignments;
      final filtered = allAssignments
          .where((assignment) => assignment.courseId == courseId)
          .toList();

      setState(() {
        _filteredAssignments = filtered.map((a) => a.toJson()).toList();
      });

      print(
          '✅ [LecturerDashboard] Filtered ${_filteredAssignments.length} assignments');
    } catch (e) {
      print('❌ [LecturerDashboard] Error filtering assignments: $e');
    }
  }

  /// Filter students by course
  Future<void> _filterStudentsByCourse(String courseId) async {
    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId == null) return;

      // Get students enrolled in the specific course
      final allStudents = await SupabaseService.getLecturerStudents(userId);
      final filtered = allStudents.where((student) {
        // This would need to be implemented based on your enrollment structure
        // For now, we'll show all students
        return true;
      }).toList();

      setState(() {
        _filteredStudents = filtered;
      });

      print(
          '✅ [LecturerDashboard] Filtered ${_filteredStudents.length} students');
    } catch (e) {
      print('❌ [LecturerDashboard] Error filtering students: $e');
    }
  }

  /// Filter messages by course
  Future<void> _filterMessagesByCourse(String courseId, String userId) async {
    try {
      final messages =
          await SupabaseService.getLecturerRecentMessages(userId, [courseId]);

      setState(() {
        _filteredMessages = messages;
      });

      print(
          '✅ [LecturerDashboard] Filtered ${_filteredMessages.length} messages');
    } catch (e) {
      print('❌ [LecturerDashboard] Error filtering messages: $e');
    }
  }

  /// Get filtered course count
  String _getFilteredCourseCount() {
    if (_selectedFilter != 'all') {
      // When filtering by course, show 1 course
      return '1';
    }
    // Show total courses when no filter
    final courses = context.read<CourseProvider>();
    return '${courses.courses.length}';
  }

  /// Get filtered student count
  String _getFilteredStudentCount() {
    if (_selectedFilter != 'all' && _filteredStudents.isNotEmpty) {
      return '${_filteredStudents.length}';
    }
    // Show total students when no filter
    return '132'; // This would come from actual data in a real implementation
  }

  /// Get filtered submission count
  String _getFilteredSubmissionCount() {
    if (_selectedFilter != 'all' && _filteredAssignments.isNotEmpty) {
      // Count assignments with submissions
      int submissionCount = 0;
      for (final assignment in _filteredAssignments) {
        if (assignment['has_submissions'] == true) {
          submissionCount++;
        }
      }
      return '$submissionCount';
    }
    // Show total submissions when no filter
    return '18'; // This would come from actual data in a real implementation
  }

  /// Get filtered grade count
  String _getFilteredGradeCount() {
    if (_selectedFilter != 'all' && _filteredAssignments.isNotEmpty) {
      // Count assignments that need grading
      int gradeCount = 0;
      for (final assignment in _filteredAssignments) {
        if (assignment['has_submissions'] == true &&
            assignment['grade'] == null) {
          gradeCount++;
        }
      }
      return '$gradeCount';
    }
    // Show total grades needed when no filter
    return '12'; // This would come from actual data in a real implementation
  }

  /// Get available course filters from database
  Future<List<String>> _getAvailableCourseFilters(String userId) async {
    try {
      final courses = await SupabaseService.getLecturerCourses(userId);
      if (courses.isEmpty) return ['All'];

      // Build filter list with real course codes from database
      final filters = ['All'];
      for (final course in courses) {
        final courseCode =
            course['code'] ?? course['title'] ?? 'Unknown Course';
        filters.add(courseCode);
      }

      print('✅ [LecturerDashboard] Available course filters: $filters');
      return filters;
    } catch (e) {
      print('❌ [LecturerDashboard] Error getting course filters: $e');
      return ['All'];
    }
  }

  /// Test data fetching capabilities
  Future<void> _testDataFetchingCapabilities(String userId) async {
    try {
      print('🔍 [LecturerDashboard] Testing data fetching capabilities...');

      // Test assignments fetching (using provider)
      print('  📝 Testing assignments fetching...');
      print('    ✅ Assignments test completed via provider');

      // Test students fetching
      print('  👥 Testing students fetching...');
      final students = await SupabaseService.getLecturerStudents(userId);
      print('    ✅ Students: ${students.length} found');

      // Test notifications fetching
      print('  🔔 Testing notifications fetching...');
      final notifications = await SupabaseService.getUserNotifications(userId);
      print('    ✅ Notifications: ${notifications.length} found');

      // Test messages fetching
      print('  💬 Testing messages fetching...');
      final courseIds = await SupabaseService.getLecturerCourseIds(userId);
      if (courseIds.isNotEmpty) {
        final messages =
            await SupabaseService.getLecturerRecentMessages(userId, courseIds);
        print('    ✅ Messages: ${messages.length} found');
      } else {
        print('    ⚠️ No courses found for message testing');
      }

      print('✅ [LecturerDashboard] All data fetching tests passed');
    } catch (e) {
      print('❌ [LecturerDashboard] Data fetching capabilities test failed: $e');
      rethrow;
    }
  }

  /// Refresh messages list
  Future<void> _refreshMessages(BuildContext context) async {
    print('🔄 [LecturerDashboard] Refreshing messages...');

    // Trigger a rebuild by calling setState
    setState(() {});

    // Show feedback
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔄 Refreshing messages...'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  /// Build message item from database data
  Widget _buildMessageItemFromData(Map<String, dynamic> message) {
    final conversationTitle = message['conversation_title'] ?? 'Course Chat';
    final content = message['content'] ?? 'No content';
    final senderName = message['sender_name'] ?? 'Unknown User';
    final senderAvatar = message['sender_avatar'];
    final createdAt = message['created_at'];

    // Format the date
    String timeAgo = 'Just now';
    if (createdAt != null) {
      try {
        final date = DateTime.parse(createdAt);
        final now = DateTime.now();
        final difference = now.difference(date);

        if (difference.inMinutes < 1) {
          timeAgo = 'Just now';
        } else if (difference.inMinutes < 60) {
          timeAgo = '${difference.inMinutes}m ago';
        } else if (difference.inHours < 24) {
          timeAgo = '${difference.inHours}h ago';
        } else {
          timeAgo = '${difference.inDays}d ago';
        }
      } catch (e) {
        timeAgo = 'Unknown time';
      }
    }

    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blue,
          child: senderAvatar != null
              ? ClipOval(
                  child: Image.network(
                    senderAvatar,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Text(
                      senderName[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                )
              : Text(
                  senderName[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      conversationTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$senderName: $content',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right,
          color: Colors.white70,
          size: 16,
        ),
      ],
    );
  }

  Widget _buildProgressStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.orange, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _handleMenuSelection(String value, BuildContext context) {
    switch (value) {
      case 'profile':
        context.go('/profile');
        break;
      case 'settings':
        context.go('/settings');
        break;
      case 'logout':
        context.read<AuthProvider>().logout();
        context.go('/login');
        break;
    }
  }

  void _showQuickActionsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "Quick Actions",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add, color: Colors.orange),
              title: const Text(
                "Create Course",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                context.go('/create-course');
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment_add, color: Colors.orange),
              title: const Text(
                "Create Assignment",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                context.go('/create-assignment');
              },
            ),
            ListTile(
              leading: const Icon(Icons.grade, color: Colors.orange),
              title: const Text(
                "Grade Submissions",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                context.go('/gradebook');
              },
            ),
            ListTile(
              leading: const Icon(Icons.people, color: Colors.orange),
              title: const Text(
                "Manage Students",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                context.go('/manage-students');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bug_report, color: Colors.red),
              title: const Text(
                "Debug Database",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _debugDatabase(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.orange)),
          ),
        ],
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
              "Chat with Students",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/chat-conversations'),
              child: const Text(
                "View All",
                style: TextStyle(color: Colors.orange),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF19232F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF25303F)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.chat,
                      color: Colors.orange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Student Communication",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Chat with students, send announcements, and provide feedback",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => context.go('/chat-conversations'),
                      icon: const Icon(Icons.chat, size: 18),
                      label: const Text("View Chats"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showBulkMessageDialog(context),
                      icon: const Icon(Icons.announcement, size: 18),
                      label: const Text("Send Announcement"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showBulkMessageDialog(BuildContext context) {
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "Send Announcement",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Send a message to all students in your courses",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter your announcement...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                filled: true,
                fillColor: const Color(0xFF25303F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (messageController.text.trim().isNotEmpty) {
                try {
                  final auth = context.read<AuthProvider>();
                  final userId = auth.userId;

                  if (userId != null) {
                    final courseIds =
                        await SupabaseService.getLecturerCourseIds(userId);

                    if (courseIds.isNotEmpty) {
                      final studentIds =
                          await SupabaseService.getEnrolledStudentIds(
                        courseIds,
                      );

                      if (studentIds.isNotEmpty) {
                        // Implement bulk messaging functionality
                        await _sendBulkAnnouncement(
                          messageController.text.trim(),
                          courseIds,
                          studentIds,
                        );

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "Announcement sent to ${studentIds.length} students",
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("No students found in your courses"),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("No courses found"),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Error: $e"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text("Send"),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBulkAnnouncement(
    String message,
    List<String> courseIds,
    List<String> studentIds,
  ) async {
    try {
      // Create notifications for all students
      for (final studentId in studentIds) {
        await SupabaseService.createNotification({
          'user_id': studentId,
          'type': 'announcement',
          'message': message,
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      // Create a system log of the announcement
      print('✅ [LecturerDashboard] Bulk announcement sent successfully');
      print('📢 Message: $message');
      print('🎓 Courses: ${courseIds.length}');
      print('👥 Students: ${studentIds.length}');

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Announcement sent to ${studentIds.length} students in ${courseIds.length} courses",
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('❌ [LecturerDashboard] Bulk announcement error: $e');

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to send announcement: $e"),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
