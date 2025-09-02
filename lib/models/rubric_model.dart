class Rubric {
  final String id;
  final String assignmentId;
  final String criteria;
  final String description;
  final int maxScore;
  final int weight; // percentage weight of this criteria
  final DateTime createdAt;
  final DateTime updatedAt;

  Rubric({
    required this.id,
    required this.assignmentId,
    required this.criteria,
    required this.description,
    required this.maxScore,
    required this.weight,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Rubric.fromJson(Map<String, dynamic> json) {
    return Rubric(
      id: json['id'] ?? '',
      assignmentId: json['assignment_id'] ?? '',
      criteria: json['criteria'] ?? '',
      description: json['description'] ?? '',
      maxScore: json['max_score'] ?? 0,
      weight: json['weight'] ?? 100,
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
      'criteria': criteria,
      'description': description,
      'max_score': maxScore,
      'weight': weight,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
