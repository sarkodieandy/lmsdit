class Enrollment {
  final String id;
  final String studentId;
  final String courseId;
  final String status; // 'enrolled', 'completed', 'dropped'
  final DateTime enrolledAt;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Enrollment({
    required this.id,
    required this.studentId,
    required this.courseId,
    required this.status,
    required this.enrolledAt,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    return Enrollment(
      id: json['id'] ?? '',
      studentId: json['student_id'] ?? '',
      courseId: json['course_id'] ?? '',
      status: json['status'] ?? 'enrolled',
      enrolledAt: json['enrolled_at'] != null
          ? DateTime.parse(json['enrolled_at'])
          : DateTime.now(),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'course_id': courseId,
      'status': status,
      'enrolled_at': enrolledAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
