class Course {
  final String id;
  final String title;
  final String code;
  final String description;
  final String lecturerId;
  final int capacity;
  final int credits;
  final String duration;
  final String? schedule;
  final String? room;
  final bool isActive;
  final bool isPublished;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Course({
    required this.id,
    required this.title,
    required this.code,
    required this.description,
    required this.lecturerId,
    required this.capacity,
    required this.credits,
    required this.duration,
    this.schedule,
    this.room,
    required this.isActive,
    required this.isPublished,
    this.startDate,
    this.endDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      code: map['code'] ?? '',
      description: map['description'] ?? '',
      lecturerId: map['lecturer_id'] ?? '',
      capacity: map['capacity'] ?? 50,
      credits: map['credits'] ?? 3,
      duration: map['duration'] ?? '16 weeks',
      schedule: map['schedule'],
      room: map['room'],
      isActive: map['is_active'] ?? true,
      isPublished: map['is_published'] ?? false,
      startDate: map['start_date'] != null 
          ? DateTime.parse(map['start_date']) 
          : null,
      endDate: map['end_date'] != null 
          ? DateTime.parse(map['end_date']) 
          : null,
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at']) 
          : DateTime.now(),
      updatedAt: map['updated_at'] != null 
          ? DateTime.parse(map['updated_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'code': code,
      'description': description,
      'lecturer_id': lecturerId,
      'capacity': capacity,
      'credits': credits,
      'duration': duration,
      'schedule': schedule,
      'room': room,
      'is_active': isActive,
      'is_published': isPublished,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Course copyWith({
    String? id,
    String? title,
    String? code,
    String? description,
    String? lecturerId,
    int? capacity,
    int? credits,
    String? duration,
    String? schedule,
    String? room,
    bool? isActive,
    bool? isPublished,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Course(
      id: id ?? this.id,
      title: title ?? this.title,
      code: code ?? this.code,
      description: description ?? this.description,
      lecturerId: lecturerId ?? this.lecturerId,
      capacity: capacity ?? this.capacity,
      credits: credits ?? this.credits,
      duration: duration ?? this.duration,
      schedule: schedule ?? this.schedule,
      room: room ?? this.room,
      isActive: isActive ?? this.isActive,
      isPublished: isPublished ?? this.isPublished,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
