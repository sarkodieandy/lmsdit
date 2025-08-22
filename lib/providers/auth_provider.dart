import 'package:flutter/material.dart';
import '../models/user.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;

  User? get currentUser => _currentUser;

  Future<void> login(String username, String password) async {
    // Simulate login logic
    await Future.delayed(Duration(seconds: 1));

    // In a real app, you would validate credentials and fetch user data from an API
    if (username == 'student' && password == 'password') {
      _currentUser = User(
        id: '1',
        name: 'Student User',
        role: UserRole.student,
      );
    } else if (username == 'lecturer' && password == 'password') {
      _currentUser = User(
        id: '2',
        name: 'Lecturer User',
        role: UserRole.lecturer,
      );
    } else {
      throw Exception('Invalid credentials');
    }

    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  bool isAuthenticated() {
    return _currentUser != null;
  }

  bool isStudent() {
    return _currentUser?.role == UserRole.student;
  }

  bool isLecturer() {
    return _currentUser?.role == UserRole.lecturer;
  }

  Future<void> signUp(
    String email,
    String password,
    String role, {
    VoidCallback? onSuccess,
  }) async {
    try {
      // TODO: Implement actual sign-up logic here.
      // This would typically involve calling an authentication service
      // (e.g., Firebase Auth, custom backend API).
      await Future.delayed(Duration(seconds: 2)); // Simulate network delay

      // TODO: After successful registration, update the current user
      // and set their role.
      _currentUser = User(
        id: 'new_user_id',
        name: 'New User',
        role: role == 'student' ? UserRole.student : UserRole.lecturer,
      );
      notifyListeners();
      // Assuming UserRole is an enum or a class with static members

      onSuccess?.call();
    } catch (e) {
      // TODO: Handle sign-up errors (e.g., email already in use, weak password)
      print('Sign-up error: $e');
      rethrow; // Re-throw the error for the UI to handle
    }
  }
}
