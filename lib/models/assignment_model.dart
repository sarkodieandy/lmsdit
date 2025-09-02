// lib/models/assignment_model.dart
class Assignment {
  final String id;
  final String courseId;
  final String title;
  final String description;
  final String? instructions;
  final DateTime dueDate;
  final int maxScore;
  final List<String> fileRequirements;
  final List<String> allowedFileTypes;
  final int maxFileSize;
  final bool isPublished;
  final bool isArchived;
  final bool hasSubmissions;
  final DateTime createdAt;
  final DateTime updatedAt;

  Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    this.instructions,
    required this.dueDate,
    required this.maxScore,
    required this.fileRequirements,
    required this.allowedFileTypes,
    required this.maxFileSize,
    required this.isPublished,
    required this.isArchived,
    required this.hasSubmissions,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    try {
      // Validate required fields
      if (json['id'] == null || json['id'].toString().isEmpty) {
        throw Exception('Assignment ID is required');
      }
      
      if (json['title'] == null || json['title'].toString().isEmpty) {
        throw Exception('Assignment title is required');
      }
      
      if (json['course_id'] == null || json['course_id'].toString().isEmpty) {
        throw Exception('Course ID is required');
      }

      // Parse dates safely
      DateTime dueDate;
      try {
        dueDate = json['due_date'] != null 
            ? DateTime.parse(json['due_date'].toString()) 
            : DateTime.now().add(const Duration(days: 7)); // Default to 1 week from now
      } catch (e) {
        print('⚠️ [Assignment] Invalid due_date format: ${json['due_date']}, using default');
        dueDate = DateTime.now().add(const Duration(days: 7));
      }

      DateTime createdAt;
      try {
        createdAt = json['created_at'] != null 
            ? DateTime.parse(json['created_at'].toString()) 
            : DateTime.now();
      } catch (e) {
        print('⚠️ [Assignment] Invalid created_at format: ${json['created_at']}, using now');
        createdAt = DateTime.now();
      }

      DateTime updatedAt;
      try {
        updatedAt = json['updated_at'] != null 
            ? DateTime.parse(json['updated_at'].toString()) 
            : DateTime.now();
      } catch (e) {
        print('⚠️ [Assignment] Invalid updated_at format: ${json['updated_at']}, using now');
        updatedAt = DateTime.now();
      }

      // Parse lists safely
      List<String> fileRequirements;
      try {
        if (json['file_requirements'] is List) {
          fileRequirements = List<String>.from(json['file_requirements']);
        } else if (json['file_requirements'] is String) {
          // Handle case where it might be a JSON string
          fileRequirements = [json['file_requirements']];
        } else {
          fileRequirements = [];
        }
      } catch (e) {
        print('⚠️ [Assignment] Invalid file_requirements format, using empty list');
        fileRequirements = [];
      }

      List<String> allowedFileTypes;
      try {
        if (json['allowed_file_types'] is List) {
          allowedFileTypes = List<String>.from(json['allowed_file_types']);
        } else if (json['allowed_file_types'] is String) {
          // Handle case where it might be a JSON string
          allowedFileTypes = [json['allowed_file_types']];
        } else {
          allowedFileTypes = ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'];
        }
      } catch (e) {
        print('⚠️ [Assignment] Invalid allowed_file_types format, using defaults');
        allowedFileTypes = ['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'];
      }

      return Assignment(
        id: json['id'].toString(),
        courseId: json['course_id'].toString(),
        title: json['title'].toString(),
        description: json['description']?.toString() ?? 'No description provided',
        instructions: json['instructions']?.toString(),
        dueDate: dueDate,
        maxScore: (json['max_score'] as num?)?.toInt() ?? 100,
        fileRequirements: fileRequirements,
        allowedFileTypes: allowedFileTypes,
        maxFileSize: (json['max_file_size'] as num?)?.toInt() ?? 10485760,
        isPublished: json['is_published'] == true,
        isArchived: json['is_archived'] == true,
        hasSubmissions: json['has_submissions'] == true,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    } catch (e) {
      print('❌ [Assignment] Failed to parse assignment JSON: $e');
      print('❌ [Assignment] JSON data: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'course_id': courseId,
      'title': title,
      'description': description,
      'instructions': instructions,
      'due_date': dueDate.toIso8601String(),
      'max_score': maxScore,
      'file_requirements': fileRequirements,
      'allowed_file_types': allowedFileTypes,
      'max_file_size': maxFileSize,
      'is_published': isPublished,
      'is_archived': isArchived,
      'has_submissions': hasSubmissions,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Assignment copyWith({
    String? id,
    String? courseId,
    String? title,
    String? description,
    String? instructions,
    DateTime? dueDate,
    int? maxScore,
    List<String>? fileRequirements,
    List<String>? allowedFileTypes,
    int? maxFileSize,
    bool? isPublished,
    bool? isArchived,
    bool? hasSubmissions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Assignment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      description: description ?? this.description,
      instructions: instructions ?? this.instructions,
      dueDate: dueDate ?? this.dueDate,
      maxScore: maxScore ?? this.maxScore,
      fileRequirements: fileRequirements ?? this.fileRequirements,
      allowedFileTypes: allowedFileTypes ?? this.allowedFileTypes,
      maxFileSize: maxFileSize ?? this.maxFileSize,
      isPublished: isPublished ?? this.isPublished,
      isArchived: isArchived ?? this.isArchived,
      hasSubmissions: hasSubmissions ?? this.hasSubmissions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Submission {
  final String id;
  final String assignmentId;
  final String studentId;
  final String? fileUrl;
  final String? fileName;
  final String? comment;
  final DateTime submittedAt;
  final String status;
  final int? grade;
  final String? feedback;
  final String? gradedBy;
  final DateTime? gradedAt;

  Submission({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    this.fileUrl,
    this.fileName,
    this.comment,
    required this.submittedAt,
    required this.status,
    this.grade,
    this.feedback,
    this.gradedBy,
    this.gradedAt,
  });

  factory Submission.fromJson(Map<String, dynamic> json) {
    return Submission(
      id: json['id'] ?? '',
      assignmentId: json['assignment_id'] ?? '',
      studentId: json['student_id'] ?? '',
      fileUrl: json['file_url'],
      fileName: json['file_name'],
      comment: json['comment'],
      submittedAt: json['submitted_at'] != null 
          ? DateTime.parse(json['submitted_at']) 
          : DateTime.now(),
      status: json['status'] ?? 'submitted',
      grade: json['grade'],
      feedback: json['feedback'],
      gradedBy: json['graded_by'],
      gradedAt: json['graded_at'] != null 
          ? DateTime.parse(json['graded_at']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assignment_id': assignmentId,
      'student_id': studentId,
      'file_url': fileUrl,
      'file_name': fileName,
      'comment': comment,
      'submitted_at': submittedAt.toIso8601String(),
      'status': status,
      'grade': grade,
      'feedback': feedback,
      'graded_by': gradedBy,
      'graded_at': gradedAt?.toIso8601String(),
    };
  }
}

class Rubric {
  final String id;
  final String assignmentId;
  final String criteria;
  final String? description;
  final int maxScore;
  final double weight;

  Rubric({
    required this.id,
    required this.assignmentId,
    required this.criteria,
    this.description,
    required this.maxScore,
    required this.weight,
  });

  factory Rubric.fromJson(Map<String, dynamic> json) {
    return Rubric(
      id: json['id'] ?? '',
      assignmentId: json['assignment_id'] ?? '',
      criteria: json['criteria'] ?? '',
      description: json['description'],
      maxScore: json['max_score'] ?? 0,
      weight: (json['weight'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'assignment_id': assignmentId,
    'criteria': criteria,
    'description': description,
    'max_score': maxScore,
    'weight': weight,
  };
}
