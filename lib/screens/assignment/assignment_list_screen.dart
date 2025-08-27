// lib/screens/assignment/assignment_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:myapp/providers/assignment_provider.dart';
import 'package:myapp/providers/auth_provider.dart';
import 'package:myapp/models/assignment_model.dart';

class AssignmentListScreen extends StatefulWidget {
  const AssignmentListScreen({super.key});

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  String _selectedStatus = 'All';
  String _selectedCourse = 'All Courses';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _statusFilters = ['All', 'In Progress', 'Due Soon'];
  final List<String> _courseFilters = [
    'All Courses',
    'Math 140',
    'CS 201',
    'ENG 102',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().userId;
      if (userId != null) {
        context.read<AssignmentProvider>().fetchAssignments(userId);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assignments = context.watch<AssignmentProvider>().assignments;
    final isLoading = context.watch<AssignmentProvider>().isLoading;
    final error = context.watch<AssignmentProvider>().error;

    // Filter assignments based on search and filters
    final filteredAssignments = _filterAssignments(assignments);

    // Separate assignments into "This Week" and "Earlier"
    final thisWeekAssignments = _getThisWeekAssignments(filteredAssignments);
    final earlierAssignments = _getEarlierAssignments(filteredAssignments);

    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          "Assignments",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Error: $error',
                        style: const TextStyle(color: Colors.white),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final userId = context.read<AuthProvider>().userId;
                          if (userId != null) {
                            context.read<AssignmentProvider>().fetchAssignments(
                                  userId,
                                );
                          }
                        },
                        child: const Text('Retry'),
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

                    // Assignments List
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // This Week Section
                          if (thisWeekAssignments.isNotEmpty) ...[
                            _buildSectionHeader(
                              "This Week",
                              "${thisWeekAssignments.length} assignments",
                              _getInProgressCount(thisWeekAssignments),
                            ),
                            const SizedBox(height: 12),
                            ...thisWeekAssignments.map(
                              (assignment) => _buildAssignmentCard(assignment),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // Earlier Section
                          if (earlierAssignments.isNotEmpty) ...[
                            _buildSectionHeader(
                              "Earlier",
                              "Completed and submitted",
                              _getSubmittedCount(earlierAssignments),
                            ),
                            const SizedBox(height: 12),
                            ...earlierAssignments.map(
                              (assignment) => _buildAssignmentCard(assignment),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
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
              context.go('/dashboard');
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
    final now = DateTime.now();
    final daysUntilDue = assignment.dueDate.difference(now).inDays;
    final isOverdue =
        assignment.dueDate.isBefore(now) && !assignment.hasSubmissions;
    final isDueSoon = daysUntilDue <= 2 && daysUntilDue >= 0;

    String statusText;
    Color statusColor;
    double progress;

    if (assignment.hasSubmissions) {
      statusText =
          "Submitted"; // TODO: Check if graded when grading system is ready
      statusColor = Colors.blue;
      progress = 1.0;
    } else if (isOverdue) {
      statusText = "Overdue";
      statusColor = Colors.red;
      progress = 0.0;
    } else if (isDueSoon) {
      statusText = "Due Soon";
      statusColor = Colors.orange;
      progress = 0.2;
    } else {
      statusText = "In Progress";
      statusColor = Colors.orange;
      progress = 0.45;
    }

    String dueText;
    if (assignment.hasSubmissions) {
      dueText =
          "Submitted"; // TODO: Check if graded when grading system is ready
    } else if (daysUntilDue == 0) {
      dueText = "Due Today";
    } else if (daysUntilDue == 1) {
      dueText = "Due Tomorrow";
    } else if (daysUntilDue > 1) {
      dueText = "Due in $daysUntilDue days";
    } else {
      dueText = "Overdue";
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
                      "Course - ${assignment.title}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dueText,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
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
          LinearProgressIndicator(
            value: progress,
            backgroundColor: const Color(0xFF25303F),
            valueColor: AlwaysStoppedAnimation<Color>(statusColor),
          ),
        ],
      ),
    );
  }

  List<Assignment> _filterAssignments(List<Assignment> assignments) {
    return assignments.where((assignment) {
      // Status filter
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'In Progress' && assignment.hasSubmissions)
          return false;
        if (_selectedStatus == 'Due Soon') {
          final daysUntilDue =
              assignment.dueDate.difference(DateTime.now()).inDays;
          if (daysUntilDue > 2 || assignment.hasSubmissions) return false;
        }
      }

      // Course filter
      if (_selectedCourse != 'All Courses') {
        // TODO: Implement course filtering when course system is ready
        return false;
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!assignment.title.toLowerCase().contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  List<Assignment> _getThisWeekAssignments(List<Assignment> assignments) {
    final now = DateTime.now();
    final endOfWeek = now.add(const Duration(days: 7));

    return assignments.where((assignment) {
      return assignment.dueDate.isAfter(now) &&
          assignment.dueDate.isBefore(endOfWeek) &&
          !assignment.hasSubmissions;
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  List<Assignment> _getEarlierAssignments(List<Assignment> assignments) {
    final now = DateTime.now();

    return assignments.where((assignment) {
      return assignment.dueDate.isBefore(now) || assignment.hasSubmissions;
    }).toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
  }

  int _getInProgressCount(List<Assignment> assignments) {
    return assignments.where((assignment) => !assignment.hasSubmissions).length;
  }

  int _getSubmittedCount(List<Assignment> assignments) {
    return assignments.where((assignment) => assignment.hasSubmissions).length;
  }
}
