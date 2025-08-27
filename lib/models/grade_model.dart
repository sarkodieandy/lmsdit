class Grade {
  final String id;
  final String assignmentId;
  final String studentId;
  final String assignmentTitle;
  final String? studentName;
  final double grade;
  final String? feedback;
  final String? fileUrl;
  final List<RubricScore> rubricScores;
  final String courseTitle;
  final DateTime? gradedAt;
  final String? gradedBy;

  Grade({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    required this.assignmentTitle,
    this.studentName,
    required this.grade,
    this.feedback,
    this.fileUrl,
    required this.rubricScores,
    required this.courseTitle,
    this.gradedAt,
    this.gradedBy,
  });

  factory Grade.fromJson(Map<String, dynamic> json) {
    return Grade(
      id: json['id'] ?? '',
      assignmentId: json['assignment_id'] ?? '',
      studentId: json['student_id'] ?? '',
      assignmentTitle: json['assignment_title'] ?? '',
      studentName: json['student_name'],
      grade: (json['grade'] as num?)?.toDouble() ?? 0.0,
      feedback: json['feedback'],
      fileUrl: json['file_url'],
      rubricScores: (json['rubric_scores'] as List<dynamic>? ?? [])
          .map((r) => RubricScore.fromJson(r))
          .toList(),
      courseTitle: json['course_title'] ?? '',
      gradedAt: json['graded_at'] != null 
          ? DateTime.parse(json['graded_at']) 
          : null,
      gradedBy: json['graded_by'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'assignment_id': assignmentId,
      'student_id': studentId,
      'assignment_title': assignmentTitle,
      'student_name': studentName,
      'grade': grade,
      'feedback': feedback,
      'file_url': fileUrl,
      'rubric_scores': rubricScores.map((r) => r.toJson()).toList(),
      'course_title': courseTitle,
      'graded_at': gradedAt?.toIso8601String(),
      'graded_by': gradedBy,
    };
  }

  Grade copyWith({
    String? id,
    String? assignmentId,
    String? studentId,
    String? assignmentTitle,
    String? studentName,
    double? grade,
    String? feedback,
    String? fileUrl,
    List<RubricScore>? rubricScores,
    String? courseTitle,
    DateTime? gradedAt,
    String? gradedBy,
  }) {
    return Grade(
      id: id ?? this.id,
      assignmentId: assignmentId ?? this.assignmentId,
      studentId: studentId ?? this.studentId,
      assignmentTitle: assignmentTitle ?? this.assignmentTitle,
      studentName: studentName ?? this.studentName,
      grade: grade ?? this.grade,
      feedback: feedback ?? this.feedback,
      fileUrl: fileUrl ?? this.fileUrl,
      rubricScores: rubricScores ?? this.rubricScores,
      courseTitle: courseTitle ?? this.courseTitle,
      gradedAt: gradedAt ?? this.gradedAt,
      gradedBy: gradedBy ?? this.gradedBy,
    );
  }
}

class RubricScore {
  final String id;
  final String submissionId;
  final String rubricId;
  final String criteria;
  final double score;
  final String? feedback;
  final DateTime createdAt;

  RubricScore({
    required this.id,
    required this.submissionId,
    required this.rubricId,
    required this.criteria,
    required this.score,
    this.feedback,
    required this.createdAt,
  });

  factory RubricScore.fromJson(Map<String, dynamic> json) {
    return RubricScore(
      id: json['id'] ?? '',
      submissionId: json['submission_id'] ?? '',
      rubricId: json['rubric_id'] ?? '',
      criteria: json['criteria'] ?? '',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      feedback: json['feedback'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'submission_id': submissionId,
      'rubric_id': rubricId,
      'criteria': criteria,
      'score': score,
      'feedback': feedback,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
