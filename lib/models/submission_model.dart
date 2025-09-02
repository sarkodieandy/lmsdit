class Submission {
  final String id;
  final String assignmentId;
  final String studentId;
  final String? fileUrl;
  final String? comment;
  final DateTime submittedAt;
  final double? grade;
  final String? feedback;
  final String status; // 'submitted', 'graded', 'late'
  final DateTime createdAt;
  final DateTime updatedAt;

  Submission({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    this.fileUrl,
    this.comment,
    required this.submittedAt,
    this.grade,
    this.feedback,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Submission.fromJson(Map<String, dynamic> json) {
    return Submission(
      id: json['id'] ?? '',
      assignmentId: json['assignment_id'] ?? '',
      studentId: json['student_id'] ?? '',
      fileUrl: json['file_url'],
      comment: json['comment'],
      submittedAt: json['submitted_at'] != null
          ? DateTime.parse(json['submitted_at'])
          : DateTime.now(),
      grade: json['grade']?.toDouble(),
      feedback: json['feedback'],
      status: json['status'] ?? 'submitted',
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
      'assignment_id': assignmentId,
      'student_id': studentId,
      'file_url': fileUrl,
      'comment': comment,
      'submitted_at': submittedAt.toIso8601String(),
      'grade': grade,
      'feedback': feedback,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
