import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CourseMaterialsScreen extends StatefulWidget {
  final String courseId;

  const CourseMaterialsScreen({super.key, required this.courseId});

  @override
  State<CourseMaterialsScreen> createState() => _CourseMaterialsScreenState();
}

class _CourseMaterialsScreenState extends State<CourseMaterialsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        elevation: 0,
        title: const Text(
          'Course Materials',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Navigate back to the appropriate dashboard based on user role
            // Since this screen doesn't have access to auth provider, we'll use a generic approach
            // Users can navigate back to their dashboard from the bottom navigation
            context.go('/lecturer-dashboard');
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showAddMaterialDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Course Info Header
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF19232F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.school,
                    color: Colors.orange,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Course Materials',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Course ID: ${widget.courseId}',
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
          ),

          // Materials List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _getSampleMaterials().length,
              itemBuilder: (context, index) {
                final material = _getSampleMaterials()[index];
                return _buildMaterialCard(material);
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getSampleMaterials() {
    return [
      {
        'id': '1',
        'title': 'Introduction to Computer Science',
        'type': 'lecture',
        'duration': '1h 30m',
        'date': '2024-01-15',
        'status': 'available',
      },
      {
        'id': '2',
        'title': 'Data Structures Fundamentals',
        'type': 'document',
        'size': '2.5 MB',
        'date': '2024-01-16',
        'status': 'available',
      },
      {
        'id': '3',
        'title': 'Programming Assignment 1',
        'type': 'assignment',
        'dueDate': '2024-01-20',
        'status': 'active',
      },
      {
        'id': '4',
        'title': 'Course Syllabus',
        'type': 'document',
        'size': '500 KB',
        'date': '2024-01-10',
        'status': 'available',
      },
    ];
  }

  Widget _buildMaterialCard(Map<String, dynamic> material) {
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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getMaterialTypeColor(material['type']).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getMaterialTypeIcon(material['type']),
              color: _getMaterialTypeColor(material['type']),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  material['title'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getMaterialTypeText(material['type']),
                  style: TextStyle(
                    color: Colors.orange.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getMaterialDetails(material),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getStatusColor(material['status']).withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              material['status'],
              style: TextStyle(
                color: _getStatusColor(material['status']),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getMaterialTypeColor(String type) {
    switch (type) {
      case 'lecture':
        return Colors.blue;
      case 'document':
        return Colors.green;
      case 'assignment':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getMaterialTypeIcon(String type) {
    switch (type) {
      case 'lecture':
        return Icons.play_circle;
      case 'document':
        return Icons.description;
      case 'assignment':
        return Icons.assignment;
      default:
        return Icons.file_present;
    }
  }

  String _getMaterialTypeText(String type) {
    switch (type) {
      case 'lecture':
        return 'Video Lecture';
      case 'document':
        return 'Document';
      case 'assignment':
        return 'Assignment';
      default:
        return 'Material';
    }
  }

  String _getMaterialDetails(Map<String, dynamic> material) {
    switch (material['type']) {
      case 'lecture':
        return '${material['duration']} • ${material['date']}';
      case 'document':
        return '${material['size']} • ${material['date']}';
      case 'assignment':
        return 'Due: ${material['dueDate']}';
      default:
        return material['date'] ?? '';
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'active':
        return Colors.orange;
      case 'upcoming':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  void _showAddMaterialDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          'Add Course Material',
          style: TextStyle(color: Colors.white),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'This feature will allow lecturers to upload course materials like lectures, documents, and assignments.',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }
}
