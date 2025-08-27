import 'package:flutter/foundation.dart';
import '../models/course_model.dart';
import '../services/course_service.dart';

class CourseProvider extends ChangeNotifier {
  List<Course> _courses = [];
  bool _isLoading = false;
  String? _error;

  CourseProvider();

  List<Course> get courses => _courses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Computed getters for dashboard stats
  int get totalCourses => _courses.length;
  int get activeCourses => _courses.where((course) => course.isActive).length;
  int get totalStudents => 0; // TODO: Implement when enrollment system is ready
  int get totalAssignments =>
      0; // TODO: Implement when assignment system is ready

  Future<void> fetchLecturerCourses(String lecturerId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Fetch courses from Supabase
      final courseService = CourseService();
      _courses = await courseService.getInstructorCourses(lecturerId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createCourse(Course course) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final courseService = CourseService();
      final courseData = {
        'courseCode': course.code,
        'courseName': course.title,
        'description': course.description,
        'instructorId': course.lecturerId,
        'instructorName': 'Lecturer', // TODO: Get actual lecturer name
        'credits': course.credits,
        'duration': course.duration,
        'schedule': course.schedule,
        'room': course.room,
        'maxStudents': course.capacity,
        'isActive': course.isActive,
        'isPublished': false,
        'startDate': DateTime.now().toIso8601String(),
        'endDate': DateTime.now()
            .add(const Duration(days: 112))
            .toIso8601String(), // 16 weeks
      };

      await courseService.createCourse(courseData);

      // Refresh the list
      await fetchLecturerCourses(course.lecturerId);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateCourse(
      String courseId, Map<String, dynamic> updates) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final courseService = CourseService();
      await courseService.updateCourse(courseId, updates);

      // Refresh the list
      if (_courses.isNotEmpty) {
        await fetchLecturerCourses(_courses.first.lecturerId);
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteCourse(String courseId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final courseService = CourseService();
      await courseService.deleteCourse(courseId);

      // Remove from local list
      _courses.removeWhere((c) => c.id == courseId);
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllCourses() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final courseService = CourseService();
      _courses = await courseService.getAllCourses();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchEnrolledCourses(String studentId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final courseService = CourseService();
      _courses = await courseService.getEnrolledCourses(studentId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Course? getCourseById(String id) {
    try {
      return _courses.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void clearCourses() {
    _courses.clear();
    notifyListeners();
  }
}
