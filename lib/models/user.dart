enum UserRole {
  student,
  lecturer,
}

class User {
  final String id;
  final String name;
  final UserRole role; // Keep the role as UserRole enum

  User({required this.id, required this.name, required this.role});

  // Factory method to create User from JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      role: UserRole.values.firstWhere(
          (e) => e.toString().split('.').last == json['role']),
    );
  }

  // Add a factory method to create User from String role
  factory User.fromRoleString({
    required String id,
    required String name,
    required String roleString,
  }) {
    // Convert the String role to UserRole enum
    UserRole role = UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == roleString,
        orElse: () => UserRole.student); // Provide a default role if not found

    return User(id: id, name: name, role: role);
  }


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'role': role.toString().split('.').last,
    };
  }
}
