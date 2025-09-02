// lib/screens/assignment/lecturer_assignment_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:myapp/providers/assignment_provider.dart';
import 'package:myapp/providers/auth_provider.dart';
import 'package:myapp/models/assignment_model.dart';
import 'package:myapp/services/supabase_service.dart';

class LecturerAssignmentScreen extends StatefulWidget {
  const LecturerAssignmentScreen({super.key});

  @override
  State<LecturerAssignmentScreen> createState() =>
      _LecturerAssignmentScreenState();
}

class _LecturerAssignmentScreenState extends State<LecturerAssignmentScreen> {
  String _selectedStatus = 'All';
  String _selectedCourse = 'All Courses';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Student list state
  List<Map<String, dynamic>> _students = [];
  bool _isLoadingStudents = false;
  String? _studentSearchQuery = '';
  final TextEditingController _studentSearchController =
      TextEditingController();

  final List<String> _statusFilters = ['All', 'Active', 'Draft', 'Archived'];
  final List<String> _courseFilters = [
    'All Courses',
    'CS 201',
    'AI 210',
    'SE 120',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().userId;
      if (userId != null) {
        context.read<AssignmentProvider>().fetchLecturerAssignments(userId);
        _loadStudents();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _studentSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    if (_isLoadingStudents) return;

    setState(() {
      _isLoadingStudents = true;
    });

    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId != null) {
        final students = await SupabaseService.getLecturerStudents(userId);
        if (mounted) {
          setState(() {
            _students = students;
            _isLoadingStudents = false;
          });
        }
      }
    } catch (e) {
      print('❌ [LecturerAssignmentScreen] Error loading students: $e');
      if (mounted) {
        setState(() {
          _isLoadingStudents = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load students: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      final assignments = context.watch<AssignmentProvider>().assignments;
      final isLoading = context.watch<AssignmentProvider>().isLoading;
      final error = context.watch<AssignmentProvider>().error;

      // Filter assignments based on search and filters
      final filteredAssignments = _filterAssignments(assignments);

      return Scaffold(
        backgroundColor: const Color(0xFF0E1621),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0E1621),
          elevation: 0,
          title: const Text(
            "My Assignments",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.go('/lecturer-dashboard'),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.add, color: Colors.white),
              onPressed: () => context.go('/create-assignment'),
              tooltip: 'Create New Assignment',
            ),
          ],
        ),
        body: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.orange))
            : error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 64,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Unable to load assignments',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            error,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            final userId = context.read<AuthProvider>().userId;
                            if (userId != null && userId.isNotEmpty) {
                              context
                                  .read<AssignmentProvider>()
                                  .fetchLecturerAssignments(userId);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Please log in again to continue'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Status Filters
                      _buildStatusFilters(),

                      // Search and Sort
                      _buildSearchBar(),

                      // Course Filters
                      _buildCourseFilters(),

                      // Stats Overview
                      _buildStatsOverview(assignments),

                      // Assignments List
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            // Active Assignments Section
                            if (filteredAssignments.isNotEmpty) ...[
                              _buildSectionHeader(
                                "Active Assignments",
                                "${filteredAssignments.length} assignments",
                                _getActiveCount(filteredAssignments),
                              ),
                              const SizedBox(height: 12),
                              ...filteredAssignments.map(
                                (assignment) =>
                                    _buildAssignmentCard(assignment),
                              ),
                            ] else ...[
                              _buildEmptyState(),
                            ],

                            const SizedBox(height: 32),

                            // Students Section
                            _buildStudentsSection(),
                          ],
                        ),
                      ),
                    ],
                  ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.go('/create-assignment'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Create Assignment'),
        ),
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: const Color(0xFF19232F),
          selectedItemColor: Colors.orange,
          unselectedItemColor: Colors.white70,
          type: BottomNavigationBarType.fixed,
          currentIndex: 1,
          onTap: (index) {
            switch (index) {
              case 0:
                context.go('/lecturer-dashboard');
                break;
              case 2:
                context.go('/chat-conversations');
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
    } catch (e) {
      print('❌ [LecturerAssignmentScreen] Build error: $e');
      // Return a fallback scaffold if the main build fails
      return Scaffold(
        backgroundColor: const Color(0xFF0E1621),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0E1621),
          title: const Text(
            "My Assignments",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.go('/lecturer-dashboard'),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please try refreshing the page or contact support if the issue persists.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Force a rebuild
                  setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildStatusFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: _statusFilters.map((status) {
          final isSelected = _selectedStatus == status;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _selectedStatus = status;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isSelected ? Colors.orange : const Color(0xFF25303F),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search assignments",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                filled: true,
                fillColor: const Color(0xFF25303F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              // TODO: Implement sort functionality
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25303F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Sort"),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseFilters() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _courseFilters.length,
        itemBuilder: (context, index) {
          final course = _courseFilters[index];
          final isSelected = _selectedCourse == course;
          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedCourse = course;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isSelected ? Colors.orange : const Color(0xFF25303F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              child: Text(
                course,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsOverview(List<Assignment> assignments) {
    final totalAssignments = assignments.length;
    final activeAssignments =
        assignments.where((a) => !a.hasSubmissions).length;
    final submittedAssignments =
        assignments.where((a) => a.hasSubmissions).length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildStatItem("Total", totalAssignments.toString(), Colors.blue),
          _buildStatItem("Active", activeAssignments.toString(), Colors.orange),
          _buildStatItem(
            "Submitted",
            submittedAssignments.toString(),
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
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
    );
  }

  Widget _buildSectionHeader(String title, String subtitle, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            count > 0 ? "$title $count" : title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    try {
      final now = DateTime.now();
      final daysUntilDue = assignment.dueDate.difference(now).inDays;
      final isOverdue =
          assignment.dueDate.isBefore(now) && !assignment.hasSubmissions;

      String statusText;
      Color statusColor;

      if (assignment.hasSubmissions) {
        statusText = "Published";
        statusColor = Colors.green;
      } else if (isOverdue) {
        statusText = "Overdue";
        statusColor = Colors.red;
      } else if (daysUntilDue <= 2) {
        statusText = "Due Soon";
        statusColor = Colors.orange;
      } else {
        statusText = "Active";
        statusColor = Colors.blue;
      }

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assignment.title.isNotEmpty
                            ? assignment.title
                            : 'Untitled Assignment',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Course",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Due: ${assignment.dueDate.toString().substring(0, 10)}",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _editAssignment(assignment),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text("Edit"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25303F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _viewSubmissions(assignment),
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text("View"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _showDeleteDialog(assignment),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Delete Assignment',
                ),
              ],
            ),
          ],
        ),
      );
    } catch (e) {
      print('❌ [LecturerAssignmentScreen] Error building assignment card: $e');
      // Return a fallback card instead of crashing
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assignment (Error Loading)',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Unable to load assignment details",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    "Error",
                    style: TextStyle(
                      color: Colors.white,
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
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 64,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            "No assignments yet",
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Create your first assignment to get started",
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context.go('/create-assignment'),
            icon: const Icon(Icons.add),
            label: const Text("Create Assignment"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _editAssignment(Assignment assignment) {
    // TODO: Navigate to edit assignment screen
    context.go('/edit-assignment/${assignment.id}');
  }

  void _viewSubmissions(Assignment assignment) {
    // TODO: Navigate to submissions screen
    context.go('/submissions/${assignment.id}');
  }

  void _showDeleteDialog(Assignment assignment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "Delete Assignment",
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          "Are you sure you want to delete '${assignment.title}'? This action cannot be undone.",
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteAssignment(assignment.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  void _deleteAssignment(String assignmentId) {
    // TODO: Implement delete assignment functionality
    context.read<AssignmentProvider>().deleteAssignment(assignmentId);
  }

  List<Assignment> _filterAssignments(List<Assignment> assignments) {
    return assignments.where((assignment) {
      // Status filter
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'Active' && assignment.hasSubmissions) {
          return false;
        }
        if (_selectedStatus == 'Draft' && !assignment.hasSubmissions) {
          return false;
        }
        if (_selectedStatus == 'Archived') {
          // TODO: Implement archived logic
          return false;
        }
      }

      // Course filter
      if (_selectedCourse != 'All Courses') {
        if ("Course" != _selectedCourse) return false;
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!assignment.title.toLowerCase().contains(query) &&
            !("Course".toLowerCase().contains(query) ?? false)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  int _getActiveCount(List<Assignment> assignments) {
    return assignments.where((assignment) => !assignment.hasSubmissions).length;
  }

  Widget _buildStudentsSection() {
    final filteredStudents = _students.where((student) {
      if (_studentSearchQuery?.isEmpty ?? true) return true;
      final query = _studentSearchQuery!.toLowerCase();
      final name = (student['name'] ?? '').toString().toLowerCase();
      final email = (student['email'] ?? '').toString().toLowerCase();
      final studentId = (student['student_id'] ?? '').toString().toLowerCase();
      return name.contains(query) ||
          email.contains(query) ||
          studentId.contains(query);
    }).toList();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19232F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF25303F)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Registered Students",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "${_students.length} students",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _loadStudents,
                    icon: const Icon(Icons.refresh, color: Colors.orange),
                    tooltip: 'Refresh student list',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Student Search Bar
          TextField(
            controller: _studentSearchController,
            onChanged: (value) {
              setState(() {
                _studentSearchQuery = value;
              });
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Search students by name, email, or ID...",
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
              filled: true,
              fillColor: const Color(0xFF25303F),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Students List
          if (_isLoadingStudents)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: Colors.orange),
              ),
            )
          else if (_students.isEmpty)
            _buildEmptyStudentsState()
          else if (filteredStudents.isEmpty)
            _buildNoSearchResultsState()
          else
            _buildStudentsList(filteredStudents),
        ],
      ),
    );
  }

  Widget _buildStudentsList(List<Map<String, dynamic>> students) {
    return Column(
      children: students.map((student) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF25303F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF19232F)),
          ),
          child: Row(
            children: [
              // Student Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.orange.withOpacity(0.2),
                backgroundImage: student['avatar_url'] != null &&
                        student['avatar_url'].toString().isNotEmpty
                    ? NetworkImage(student['avatar_url'])
                    : null,
                child: student['avatar_url'] == null ||
                        student['avatar_url'].toString().isEmpty
                    ? Text(
                        (student['name'] ?? 'S')[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),

              // Student Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student['name'] ?? 'Unknown Student',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      student['email'] ?? 'No email provided',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                    if (student['student_id'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${student['student_id']}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: Colors.green.withOpacity(0.8),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Available for chat',
                          style: TextStyle(
                            color: Colors.green.withOpacity(0.8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Action Buttons
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white70),
                color: const Color(0xFF19232F),
                onSelected: (value) => _handleStudentAction(value, student),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'chat',
                    child: Row(
                      children: [
                        Icon(Icons.chat, color: Colors.blue, size: 20),
                        SizedBox(width: 8),
                        Text('Send Message',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'quick_message',
                    child: Row(
                      children: [
                        Icon(Icons.message, color: Colors.green, size: 20),
                        SizedBox(width: 8),
                        Text('Quick Message',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'view_profile',
                    child: Row(
                      children: [
                        Icon(Icons.person, color: Colors.green, size: 20),
                        SizedBox(width: 8),
                        Text('View Profile',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'view_grades',
                    child: Row(
                      children: [
                        Icon(Icons.grade, color: Colors.orange, size: 20),
                        SizedBox(width: 8),
                        Text('View Grades',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'send_assignment',
                    child: Row(
                      children: [
                        Icon(Icons.assignment, color: Colors.purple, size: 20),
                        SizedBox(width: 8),
                        Text('Send Assignment',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyStudentsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            "No Students Found",
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "There are no students registered in your courses yet",
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadStudents,
            icon: const Icon(Icons.refresh),
            label: const Text("Refresh"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 48,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            "No Students Found",
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try adjusting your search terms",
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _handleStudentAction(String action, Map<String, dynamic> student) {
    switch (action) {
      case 'chat':
        // Navigate to chat with student
        context.go('/chat/${student['id']}');
        break;
      case 'view_profile':
        // Show student profile dialog
        _showStudentProfileDialog(student);
        break;
      case 'view_grades':
        // Navigate to student grades
        context.go('/student-grades/${student['id']}');
        break;
      case 'send_assignment':
        // Navigate to send assignment screen
        context.go('/send-assignment/${student['id']}');
        break;
      case 'quick_message':
        // Show quick message dialog
        _showQuickMessageDialog(student);
        break;
    }
  }

  void _showStudentProfileDialog(Map<String, dynamic> student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: Text(
          student['name'] ?? 'Student Profile',
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileInfo('Name', student['name'] ?? 'N/A'),
            _buildProfileInfo('Email', student['email'] ?? 'N/A'),
            _buildProfileInfo('Student ID', student['student_id'] ?? 'N/A'),
            _buildProfileInfo('Department', student['department'] ?? 'N/A'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/chat/${student['id']}');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send Message'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickMessageDialog(Map<String, dynamic> student) {
    final TextEditingController quickMessageController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: Text(
          'Quick Message to ${student['name'] ?? 'Student'}',
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: quickMessageController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Type your message...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                filled: true,
                fillColor: const Color(0xFF25303F),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              if (quickMessageController.text.isNotEmpty) {
                context.go(
                    '/chat/${student['id']}?message=${quickMessageController.text}');
              } else {
                context.go('/chat/${student['id']}');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
}
