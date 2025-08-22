enum UserRole {
  student,
  lecturer,
}

class User {
  final String id;
  final String name;
  final UserRole role;

  User({required this.id, required this.name, required this.role});

  // Optional: Add factory methods for creating User from JSON or other data sources
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      role: UserRole.values.firstWhere(
          (e) => e.toString().split('.').last == json['role']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role.toString().split('.').last,
    };
  }
}