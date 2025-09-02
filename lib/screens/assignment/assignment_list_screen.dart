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
      if (userId != null && userId.isNotEmpty) {
        context.read<AssignmentProvider>().fetchAssignments(userId);
      } else {
        print('⚠️ [AssignmentListScreen] No valid user ID found');
        // Show error message to user
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('User authentication error. Please log in again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });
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
    try {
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
            onPressed: () => context.go('/student-dashboard'),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.filter_list, color: Colors.white),
              onPressed: () => _showFilterDialog(),
            ),
          ],
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.orange))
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
                              context.read<AssignmentProvider>().fetchAssignments(
                                    userId,
                                  );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please log in again to continue'),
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
                      // Search and Filter Section
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Search Bar
                            TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value;
                                });
                              },
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: "Search assignments...",
                                hintStyle: TextStyle(
                                    color: Colors.white.withOpacity(0.5)),
                                filled: true,
                                fillColor: const Color(0xFF19232F),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                prefixIcon: const Icon(Icons.search,
                                    color: Colors.white70),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Filter Row
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedStatus,
                                    decoration: const InputDecoration(
                                      labelText: 'Status',
                                      border: OutlineInputBorder(),
                                      labelStyle: TextStyle(color: Colors.white70),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                            color: Colors.white30),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                            color: Colors.orange),
                                      ),
                                    ),
                                    dropdownColor: const Color(0xFF19232F),
                                    style: const TextStyle(color: Colors.white),
                                    items: _statusFilters.map((status) {
                                      return DropdownMenuItem(
                                        value: status,
                                        child: Text(status),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedStatus = value!;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedCourse,
                                    decoration: const InputDecoration(
                                      labelText: 'Course',
                                      border: OutlineInputBorder(),
                                      labelStyle: TextStyle(color: Colors.white70),
                                      enabledBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                            color: Colors.white30),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderSide: BorderSide(
                                            color: Colors.orange),
                                      ),
                                    ),
                                    dropdownColor: const Color(0xFF19232F),
                                    style: const TextStyle(color: Colors.white),
                                    items: _courseFilters.map((course) {
                                      return DropdownMenuItem(
                                        value: course,
                                        child: Text(course),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedCourse = value!;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Assignments List
                      Expanded(
                        child: filteredAssignments.isEmpty
                            ? _buildEmptyState()
                            : ListView(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                children: [
                                  if (thisWeekAssignments.isNotEmpty) ...[
                                    _buildSectionHeader(
                                        "This Week", thisWeekAssignments.length),
                                    const SizedBox(height: 8),
                                    ...thisWeekAssignments.map((assignment) =>
                                        _buildAssignmentCard(assignment)),
                                    const SizedBox(height: 24),
                                  ],
                                  if (earlierAssignments.isNotEmpty) ...[
                                    _buildSectionHeader(
                                        "Earlier", earlierAssignments.length),
                                    const SizedBox(height: 8),
                                    ...earlierAssignments.map((assignment) =>
                                        _buildAssignmentCard(assignment)),
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
      );
    } catch (e) {
      print('❌ [AssignmentListScreen] Build error: $e');
      // Return a fallback scaffold if the main build fails
      return Scaffold(
        backgroundColor: const Color(0xFF0E1621),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0E1621),
          title: const Text(
            "Assignments",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.go('/student-dashboard'),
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

  Widget _buildSectionHeader(String title, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          "$title $count",
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "Filter Assignments",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Customize your assignment view",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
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
            'No assignments found',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters or check back later',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    try {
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

      return GestureDetector(
        onTap: () => _navigateToAssignmentDetail(assignment),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF25303F),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  assignment.title.isNotEmpty
                                      ? assignment.title
                                      : 'Untitled Assignment',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.white.withOpacity(0.5),
                                size: 16,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Course: ${assignment.courseId.isNotEmpty ? assignment.courseId : 'Unknown Course'}", // TODO: Show actual course name when available
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 14,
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (assignment.hasSubmissions)
                            Icon(
                              Icons.check_circle,
                              color: Colors.white,
                              size: 14,
                            ),
                          if (assignment.hasSubmissions)
                            const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (assignment.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    assignment.description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: const Color(0xFF25303F),
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      "Max Score: ${assignment.maxScore}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      print('Error building assignment card: $e');
      return Container(); // Return an empty container to avoid crash
    }
  }

  void _navigateToAssignmentDetail(Assignment assignment) {
    context.go('/assignment-detail', extra: assignment);
  }

  List<Assignment> _filterAssignments(List<Assignment> assignments) {
    return assignments.where((assignment) {
      // Status filter
      if (_selectedStatus != 'All') {
        if (_selectedStatus == 'In Progress' && assignment.hasSubmissions) {
          return false;
        }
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
