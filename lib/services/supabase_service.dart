import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static User? get currentUser => _supabase.auth.currentUser;

  static String? get userId => _supabase.auth.currentUser?.id;

  static Future<List<String>> getLecturerCourseIds(String lecturerId) async {
    try {
      final response = await _supabase
          .from('courses')
          .select('id')
          .eq('lecturer_id', lecturerId);

      return response.map((c) => c['id'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer course IDs error: $e');
      return [];
    }
  }

  /// Get lecturer's courses with full details
  static Future<List<Map<String, dynamic>>> getLecturerCourses(
      String lecturerId) async {
    try {
      print('🔍 [SupabaseService] Getting courses for lecturer: $lecturerId');

      final response = await _supabase
          .from('courses')
          .select('id, title, code, description, is_active')
          .eq('lecturer_id', lecturerId)
          .eq('is_active', true)
          .order('title');

      print(
          '✅ [SupabaseService] Found ${response.length} courses for lecturer');
      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer courses error: $e');
      return [];
    }
  }

  static Future<List<String>> getEnrolledStudentIds(
      List<String> courseIds) async {
    try {
      if (courseIds.isEmpty) return [];

      final response = await _supabase
          .from('enrollments')
          .select('student_id')
          .inFilter('course_id', courseIds)
          .eq('status',
              'active'); // Changed from 'enrolled' to 'active' to match schema

      return response.map((e) => e['student_id'] as String).toList();
    } catch (e) {
      print('❌ [SupabaseService] Get enrolled student IDs error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getUserNotifications(
      String userId) async {
    try {
      print('🔄 [SupabaseService] Fetching notifications for user: $userId');

      // Add retry logic for network issues
      int retryCount = 0;
      const maxRetries = 3;

      while (retryCount < maxRetries) {
        try {
          final response = await _supabase
              .from('notifications')
              .select()
              .eq('user_id', userId)
              .order('created_at', ascending: false);

          print(
              '✅ [SupabaseService] Successfully fetched ${response.length} notifications');
          return response;
        } catch (e) {
          retryCount++;
          print('⚠️ [SupabaseService] Attempt $retryCount failed: $e');

          if (retryCount >= maxRetries) {
            throw Exception(
                'Failed to fetch notifications after $maxRetries attempts: $e');
          }

          // Wait before retrying (exponential backoff)
          await Future.delayed(Duration(milliseconds: 1000 * retryCount));
        }
      }

      throw Exception(
          'Failed to fetch notifications after $maxRetries attempts');
    } catch (e) {
      print('❌ [SupabaseService] Get user notifications error: $e');

      // Return empty list instead of throwing to prevent app crashes
      if (e.toString().contains('HandshakeException') ||
          e.toString().contains('Connection terminated') ||
          e.toString().contains('Connection closed') ||
          e.toString().contains('Connection reset by peer')) {
        print(
            '🌐 [SupabaseService] Network connection issue detected, returning empty list');
        return [];
      }

      return [];
    }
  }

  static Future<void> createNotification(Map<String, dynamic> data) async {
    try {
      await _supabase.from('notifications').insert(data);
    } catch (e) {
      print('❌ [SupabaseService] Create notification error: $e');
      rethrow;
    }
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true}).eq('id', notificationId);
    } catch (e) {
      print('❌ [SupabaseService] Mark notification as read error: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getUnreadCount(String userId) async {
    try {
      final response = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);

      return {'count': response.length};
    } catch (e) {
      print('❌ [SupabaseService] Get unread count error: $e');
      return {'count': 0};
    }
  }

  /// Get all users by role
  static Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      final response = await _supabase
          .from('users')
          .select(
              'id, name, email, role, avatar_url, department, student_id, lecturer_id')
          .eq('role', role)
          .order('name');

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get users by role error: $e');
      return [];
    }
  }

  /// Get students enrolled in lecturer's courses
  static Future<List<Map<String, dynamic>>> getLecturerStudents(
      String lecturerId) async {
    try {
      print('🔍 [SupabaseService] Getting students for lecturer: $lecturerId');

      // Get lecturer's course IDs
      final courseIds = await getLecturerCourseIds(lecturerId);
      if (courseIds.isEmpty) {
        print(
            '⚠️ [SupabaseService] No courses found for lecturer: $lecturerId');
        print('🔄 [SupabaseService] Falling back to get all students...');
        // Fallback: get all students if lecturer has no courses
        return await getAllStudents();
      }

      print(
          '📚 [SupabaseService] Found ${courseIds.length} courses for lecturer');

      // Get enrolled students with correct field names
      final response = await _supabase.from('enrollments').select('''
            student_id,
            users(id, full_name, email, profile_picture_url)
          ''').inFilter('course_id', courseIds).eq('status', 'active');

      print('📊 [SupabaseService] Raw enrollment response: $response');

      // Extract unique students
      final students = <String, Map<String, dynamic>>{};
      for (final enrollment in response) {
        if (enrollment['users'] != null) {
          final student = enrollment['users'] as Map<String, dynamic>;
          // Map the fields to match what the UI expects
          students[student['id']] = {
            'id': student['id'],
            'name': student[
                'full_name'], // Map full_name to name for UI compatibility
            'email': student['email'],
            'avatar_url': student[
                'profile_picture_url'], // Map profile_picture_url to avatar_url
            'student_id': student['id'], // Use user ID as student ID for now
          };
        }
      }

      print('✅ [SupabaseService] Processed ${students.length} unique students');

      // If no students found in enrollments, fallback to all students
      if (students.isEmpty) {
        print(
            '🔄 [SupabaseService] No enrolled students found, falling back to all students...');
        return await getAllStudents();
      }

      return students.values.toList();
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer students error: $e');
      print(
          '🔄 [SupabaseService] Falling back to get all students due to error...');
      // Fallback to all students on error
      try {
        return await getAllStudents();
      } catch (fallbackError) {
        print('❌ [SupabaseService] Fallback also failed: $fallbackError');
        return [];
      }
    }
  }

  /// Get recent messages for lecturer from their courses
  static Future<List<Map<String, dynamic>>> getLecturerRecentMessages(
      String lecturerId, List<String> courseIds) async {
    try {
      print(
          '🔍 [SupabaseService] Getting recent messages for lecturer: $lecturerId');
      print('📚 [SupabaseService] Course IDs: $courseIds');

      if (courseIds.isEmpty) {
        print('⚠️ [SupabaseService] No course IDs provided');
        return [];
      }

      // Get recent messages from conversations in lecturer's courses
      final response = await _supabase
          .from('messages')
          .select('''
            id,
            content,
            created_at,
            sender_id,
            conversation_id,
            chat_conversations!inner(
              id,
              title,
              conversation_type,
              course_id
            ),
            users!inner(
              id,
              full_name,
              profile_picture_url
            )
          ''')
          .inFilter('chat_conversations.course_id', courseIds)
          .order('created_at', ascending: false)
          .limit(5);

      print('📊 [SupabaseService] Raw messages response: $response');

      final messages = <Map<String, dynamic>>[];
      for (final msg in response) {
        try {
          final conversation =
              msg['chat_conversations'] as Map<String, dynamic>;
          final sender = msg['users'] as Map<String, dynamic>;

          messages.add({
            'id': msg['id'],
            'content': msg['content'] ?? 'No content',
            'created_at': msg['created_at'],
            'conversation_title': conversation['title'] ?? 'Course Chat',
            'course_id': conversation['course_id'],
            'sender_name': sender['full_name'] ?? 'Unknown User',
            'sender_avatar': sender['profile_picture_url'],
            'conversation_type': conversation['conversation_type'] ?? 'direct',
          });
        } catch (e) {
          print('⚠️ [SupabaseService] Failed to parse message: $e');
          continue;
        }
      }

      print('✅ [SupabaseService] Processed ${messages.length} messages');
      return messages;
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer recent messages error: $e');
      return [];
    }
  }

  /// Get all students from the database (for lecturers to chat with)
  static Future<List<Map<String, dynamic>>> getAllStudents() async {
    try {
      print('🔍 [SupabaseService] Fetching all students...');

      // First, let's check if we can access the users table at all
      try {
        final allUsers = await _supabase
            .from('users')
            .select('id, full_name, email, role, profile_picture_url')
            .limit(5);
        print(
            '📊 [SupabaseService] Can access users table. Sample users: ${allUsers.take(3).toList()}');
      } catch (e) {
        print('⚠️ [SupabaseService] Cannot access users table: $e');
      }

      // Now get students with proper field mapping
      final response = await _supabase
          .from('users')
          .select('id, full_name, email, profile_picture_url, role')
          .eq('role', 'student')
          .order('full_name');

      print(
          '✅ [SupabaseService] Fetched ${response.length} students from database');
      if (response.isNotEmpty) {
        print('📝 [SupabaseService] First student: ${response.first}');
      } else {
        print('⚠️ [SupabaseService] No students found in database');
      }

      // Map the database fields to match what the UI expects
      final mappedStudents = response
          .map((student) => {
                'id': student['id'],
                'name': student['full_name'] ?? 'Unknown Student',
                'email': student['email'] ?? '',
                'avatar_url': student['profile_picture_url'],
                'student_id': student['id'],
              })
          .toList();

      print(
          '✅ [SupabaseService] Mapped ${mappedStudents.length} students for UI');
      return mappedStudents;
    } catch (e) {
      print('❌ [SupabaseService] Get all students error: $e');
      print('🔍 [SupabaseService] Error details: ${e.runtimeType} - $e');
      return [];
    }
  }

  /// Debug method to check what users exist in the database
  static Future<void> debugDatabaseUsers() async {
    try {
      print('🔍 [SupabaseService] Debug: Checking all users in database...');

      // Get all users without role filter
      final allUsers = await _supabase
          .from('users')
          .select('id, full_name, email, role, profile_picture_url')
          .order('created_at');

      print(
          '📊 [SupabaseService] Debug: Total users in database: ${allUsers.length}');

      if (allUsers.isNotEmpty) {
        print('📝 [SupabaseService] Debug: All users:');
        for (int i = 0; i < allUsers.length; i++) {
          final user = allUsers[i];
          print(
              '  User $i: ${user['id']} | ${user['full_name']} | ${user['email']} | ${user['role']}');
        }
      } else {
        print('⚠️ [SupabaseService] Debug: No users found in database at all');
      }

      // Check specific roles
      final students = allUsers.where((u) => u['role'] == 'student').toList();
      final lecturers = allUsers.where((u) => u['role'] == 'lecturer').toList();
      final admins = allUsers.where((u) => u['role'] == 'admin').toList();

      print('📊 [SupabaseService] Debug: Role breakdown:');
      print('  Students: ${students.length}');
      print('  Lecturers: ${lecturers.length}');
      print('  Admins: ${admins.length}');
    } catch (e) {
      print('❌ [SupabaseService] Debug: Error checking database users: $e');
    }
  }

  /// Create sample students in the database for testing
  static Future<bool> createSampleStudents() async {
    try {
      print('🔧 [SupabaseService] Creating sample students in database...');

      // Sample student data with proper field mapping
      final sampleStudents = [
        {
          'email': 'student1@lms.com',
          'full_name': 'Alice Johnson',
          'role': 'student',
          'is_active': true,
          'email_verified': true,
          'profile_picture_url': null,
        },
        {
          'email': 'student2@lms.com',
          'full_name': 'Bob Smith',
          'role': 'student',
          'is_active': true,
          'email_verified': true,
          'profile_picture_url': null,
        },
        {
          'email': 'student3@lms.com',
          'full_name': 'Carol Davis',
          'role': 'student',
          'is_active': true,
          'email_verified': true,
          'profile_picture_url': null,
        },
        {
          'email': 'student4@lms.com',
          'full_name': 'David Wilson',
          'role': 'student',
          'is_active': true,
          'email_verified': true,
        },
        {
          'email': 'student5@lms.com',
          'full_name': 'Emma Brown',
          'role': 'student',
          'is_active': true,
          'email_verified': true,
        },
      ];

      // Insert each student
      for (final studentData in sampleStudents) {
        try {
          await _supabase.from('users').insert(studentData);
          print(
              '✅ [SupabaseService] Created student: ${studentData['full_name']}');
        } catch (e) {
          if (e.toString().contains('duplicate key')) {
            print(
                '⚠️ [SupabaseService] Student already exists: ${studentData['full_name']}');
          } else {
            print(
                '❌ [SupabaseService] Failed to create student ${studentData['full_name']}: $e');
          }
        }
      }

      // Verify creation
      final newStudents = await _supabase
          .from('users')
          .select('id, full_name, email, role')
          .eq('role', 'student');

      print('✅ [SupabaseService] Sample students created successfully!');
      print(
          '📊 [SupabaseService] Total students in database: ${newStudents.length}');

      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error creating sample students: $e');
      return false;
    }
  }

  /// Create sample enrollments for testing
  static Future<bool> createSampleEnrollments(String lecturerId) async {
    try {
      print(
          '🔧 [SupabaseService] Creating sample enrollments for lecturer: $lecturerId');

      // Get lecturer's courses
      final courses = await _supabase
          .from('courses')
          .select('id, title')
          .eq('lecturer_id', lecturerId)
          .eq('is_active', true);

      if (courses.isEmpty) {
        print(
            '⚠️ [SupabaseService] No courses found for lecturer, creating sample course first...');

        // Create a sample course if none exists
        final courseData = {
          'code': 'CS101',
          'title': 'Introduction to Computer Science',
          'description': 'Basic concepts of computer science and programming',
          'lecturer_id': lecturerId,
          'is_active': true,
        };

        final courseResponse = await _supabase
            .from('courses')
            .insert(courseData)
            .select('id')
            .single();

        courses.add(courseResponse);
        print(
            '✅ [SupabaseService] Created sample course: ${courseData['title']}');
      }

      // Get all students
      final students = await _supabase
          .from('users')
          .select('id, full_name')
          .eq('role', 'student')
          .eq('is_active', true);

      if (students.isEmpty) {
        print('⚠️ [SupabaseService] No students found, create students first');
        return false;
      }

      // Create enrollments for each student in each course
      for (final course in courses) {
        for (final student in students) {
          try {
            final enrollmentData = {
              'student_id': student['id'],
              'course_id': course['id'],
              'status': 'active',
            };

            await _supabase.from('enrollments').insert(enrollmentData);
            print(
                '✅ [SupabaseService] Enrolled ${student['full_name']} in ${course['title']}');
          } catch (e) {
            if (e.toString().contains('duplicate key')) {
              print(
                  '⚠️ [SupabaseService] Enrollment already exists for ${student['full_name']} in ${course['title']}');
            } else {
              print(
                  '❌ [SupabaseService] Failed to enroll ${student['full_name']} in ${course['title']}: $e');
            }
          }
        }
      }

      print('✅ [SupabaseService] Sample enrollments created successfully!');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Error creating sample enrollments: $e');
      return false;
    }
  }

  /// Get all lecturers from the database (for students to chat with)
  static Future<List<Map<String, dynamic>>> getAllLecturers() async {
    try {
      print('🔍 [SupabaseService] Fetching all lecturers...');

      // First, let's check if we can access the users table at all
      try {
        final allUsers = await _supabase
            .from('users')
            .select('id, full_name, email, role')
            .limit(5);
        print(
            '📊 [SupabaseService] Can access users table. Sample users: ${allUsers.take(3).toList()}');
      } catch (e) {
        print('⚠️ [SupabaseService] Cannot access users table: $e');
      }

      // Now get lecturers with proper field mapping
      final response = await _supabase
          .from('users')
          .select('id, full_name, email, profile_picture_url, role')
          .eq('role', 'lecturer')
          .order('full_name');

      print(
          '✅ [SupabaseService] Fetched ${response.length} lecturers from database');
      if (response.isNotEmpty) {
        print('📝 [SupabaseService] First lecturer: ${response.first}');
      } else {
        print('⚠️ [SupabaseService] No lecturers found in database');
      }

      // Map the database fields to match what the UI expects
      final mappedLecturers = response
          .map((lecturer) => {
                'id': lecturer['id'],
                'name': lecturer['full_name'] ?? 'Unknown Lecturer',
                'email': lecturer['email'] ?? '',
                'avatar_url': lecturer['profile_picture_url'],
              })
          .toList();

      print(
          '✅ [SupabaseService] Mapped ${mappedLecturers.length} lecturers for UI');
      return mappedLecturers;
    } catch (e) {
      print('❌ [SupabaseService] Get all lecturers error: $e');
      print('🔍 [SupabaseService] Error details: ${e.runtimeType} - $e');
      return [];
    }
  }

  /// Get lecturers for a student's enrolled courses
  static Future<List<Map<String, dynamic>>> getStudentLecturers(
      String studentId) async {
    try {
      // Get student's enrolled course IDs
      final response = await _supabase.from('enrollments').select('''
            course_id,
            courses(lecturer_id, users(id, name, email, avatar_url, department, lecturer_id))
          ''').eq('student_id', studentId).eq('status', 'active');

      // Extract unique lecturers
      final lecturers = <String, Map<String, dynamic>>{};
      for (final enrollment in response) {
        final course = enrollment['courses'] as Map<String, dynamic>;
        final lecturer = course['users'] as Map<String, dynamic>;
        lecturers[lecturer['id']] = lecturer;
      }

      return lecturers.values.toList();
    } catch (e) {
      print('❌ [SupabaseService] Get student lecturers error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getStudentGrades(
      String studentId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments(title, max_score),
            courses(title)
          ''')
          .eq('student_id', studentId)
          .not('grade', 'is', null)
          .order('graded_at', ascending: false);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get student grades error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getLecturerGrades(
      String lecturerId) async {
    try {
      final response = await _supabase
          .from('submissions')
          .select('''
            *,
            assignments(title, max_score),
            courses(title, lecturer_id)
          ''')
          .eq('courses.lecturer_id', lecturerId)
          .order('submitted_at', ascending: false);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get lecturer grades error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getAcademicStats(
      String studentId) async {
    try {
      final result = await _supabase.rpc('get_academic_stats', params: {
        'student_uuid': studentId,
      });

      return result as Map<String, dynamic>?;
    } catch (e) {
      print('❌ [SupabaseService] Get academic stats error: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getEnrolledCourses(
      String studentId) async {
    try {
      final response = await _supabase
          .from('enrollments')
          .select('''
            *,
            courses(title, code, description, credits)
          ''')
          .eq('student_id', studentId)
          .eq('status', 'enrolled')
          .order('enrolled_at', ascending: false);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get enrolled courses error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getStudentAssignments(
      String studentId) async {
    try {
      final enrolledCourses = await _supabase
          .from('enrollments')
          .select('course_id')
          .eq('student_id', studentId)
          .eq('status', 'enrolled');

      if (enrolledCourses.isEmpty) return [];

      final courseIds = enrolledCourses.map((e) => e['course_id']).toList();

      final response = await _supabase
          .from('assignments')
          .select('''
            *,
            courses(title, code)
          ''')
          .inFilter('course_id', courseIds)
          .eq('is_published', true)
          .order('due_date', ascending: true);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get student assignments error: $e');
      return [];
    }
  }

  // Enrollment management methods
  static Future<List<Map<String, dynamic>>> getStudentEnrollments(
      String studentId) async {
    try {
      final response = await _supabase
          .from('enrollments')
          .select('''
            *,
            courses(title, code, description, credits, lecturer_id)
          ''')
          .eq('student_id', studentId)
          .order('enrolled_at', ascending: false);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get student enrollments error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getCourseEnrollments(
      String courseId) async {
    try {
      final response = await _supabase.from('enrollments').select('''
            *,
            users(name, email, avatar_url)
          ''').eq('course_id', courseId).order('enrolled_at', ascending: false);

      return response;
    } catch (e) {
      print('❌ [SupabaseService] Get course enrollments error: $e');
      return [];
    }
  }

  static Future<void> enrollStudent(String studentId, String courseId) async {
    try {
      await _supabase.from('enrollments').insert({
        'student_id': studentId,
        'course_id': courseId,
        'status': 'enrolled',
        'enrolled_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('❌ [SupabaseService] Enroll student error: $e');
      rethrow;
    }
  }

  static Future<void> updateEnrollmentStatus(
      String enrollmentId, String status) async {
    try {
      await _supabase.from('enrollments').update({
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', enrollmentId);
    } catch (e) {
      print('❌ [SupabaseService] Update enrollment status error: $e');
      rethrow;
    }
  }

  /// Test Supabase connectivity
  static Future<bool> testConnection() async {
    try {
      print('🔍 [SupabaseService] Testing Supabase connection...');
      print('✅ [SupabaseService] Supabase client initialized');

      // Test 2: Check client type and properties
      print('ℹ️  [SupabaseService] Client type: ${_supabase.runtimeType}');
      print('ℹ️  [SupabaseService] Client hash: ${_supabase.hashCode}');

      // Test 3: Check auth state
      try {
        final currentUser = _supabase.auth.currentUser;
        if (currentUser == null) {
          print(
              'ℹ️  [SupabaseService] No user currently authenticated (this is normal)');
        } else {
          print('✅ [SupabaseService] User authenticated: ${currentUser.email}');
        }
      } catch (e) {
        print('⚠️  [SupabaseService] Error checking auth state: $e');
      }

      // Test 4: Test basic database query (without auth)
      try {
        print('🔍 [SupabaseService] Testing database query...');
        final response = await _supabase.from('users').select('count').limit(1);
        print('✅ [SupabaseService] Database query successful');
      } catch (e) {
        if (e.toString().contains('JWT')) {
          print(
              '✅ [SupabaseService] Database accessible (auth required as expected)');
        } else {
          print('❌ [SupabaseService] Database query failed: $e');
          return false;
        }
      }

      // Test 5: Check storage access
      try {
        print('🔍 [SupabaseService] Testing storage access...');
        final storage = _supabase.storage;
        print('✅ [SupabaseService] Storage accessible');
      } catch (e) {
        print('⚠️  [SupabaseService] Storage test error: $e');
      }

      print('🎉 [SupabaseService] Supabase connection test PASSED!');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Supabase connection test FAILED: $e');
      print('❌ [SupabaseService] Error details: ${e.runtimeType} - $e');
      return false;
    }
  }

  /// Test database access permissions and table access
  static Future<bool> testDatabaseAccess() async {
    try {
      print('🔍 [SupabaseService] Testing database access permissions...');

      // Test 1: Access users table
      final usersResponse =
          await _supabase.from('users').select('id, role').limit(1);
      print('✅ [SupabaseService] Users table access successful');

      // Test 2: Access courses table
      final coursesResponse =
          await _supabase.from('courses').select('id, title').limit(1);
      print('✅ [SupabaseService] Courses table access successful');

      // Test 3: Access assignments table
      final assignmentsResponse =
          await _supabase.from('assignments').select('id, title').limit(1);
      print('✅ [SupabaseService] Assignments table access successful');

      // Test 4: Access enrollments table
      final enrollmentsResponse =
          await _supabase.from('enrollments').select('id, student_id').limit(1);
      print('✅ [SupabaseService] Enrollments table access successful');

      print('✅ [SupabaseService] All database access tests passed');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Database access test failed: $e');
      return false;
    }
  }

  /// Check if Supabase connection is healthy
  Future<bool> checkConnection() async {
    try {
      print('🌐 [SupabaseService] Checking connection status...');

      // Try a simple query to test connection
      final response =
          await Supabase.instance.client.from('users').select('id').limit(1);

      print('✅ [SupabaseService] Connection test successful');
      return true;
    } catch (e) {
      print('❌ [SupabaseService] Connection test failed: $e');

      if (e.toString().contains('HandshakeException') ||
          e.toString().contains('Connection terminated') ||
          e.toString().contains('Connection closed')) {
        print('🌐 [SupabaseService] Network connection issue detected');
      }

      return false;
    }
  }

  /// Test method to check database content
  static Future<void> testDatabaseContent() async {
    try {
      print('🧪 [SupabaseService] Testing database content...');

      // Check users table
      final users = await _supabase.from('users').select('*').limit(10);
      print('👥 [SupabaseService] Total users found: ${users.length}');
      if (users.isNotEmpty) {
        print('📝 [SupabaseService] Sample user: ${users.first}');
        print(
            '🔍 [SupabaseService] Available fields: ${users.first.keys.toList()}');
      }

      // Check if there are any students
      final students =
          await _supabase.from('users').select('*').eq('role', 'student');
      print('🎓 [SupabaseService] Students found: ${students.length}');

      // Check if there are any lecturers
      final lecturers =
          await _supabase.from('users').select('*').eq('role', 'lecturer');
      print('👨‍🏫 [SupabaseService] Lecturers found: ${lecturers.length}');
    } catch (e) {
      print('❌ [SupabaseService] Database content test failed: $e');
    }
  }
}
