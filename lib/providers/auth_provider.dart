import 'package:flutter/material.dart';
import '../models/user.dart'; // Assuming User class exists in user.dart

class AuthProvider with ChangeNotifier {
  User? _currentUser;

  User? get currentUser => _currentUser;

  bool get isAuthenticated => _currentUser != null;

  Future<void> login(String email, String password, String role) async {
    try {
      // TODO: Implement actual login logic (e.g., Firebase Authentication)
      // Verify email and password with your backend

      // Simulate successful authentication
      if (password == 'password') { // Replace with your actual authentication check
        // Use the fromRoleString factory constructor to create User
        _currentUser = User.fromRoleString(id: 'some_user_id', name: email, roleString: role);
      } else {
        throw Exception('Invalid credentials');
      }

      notifyListeners();
    } catch (e) {
      print('Error during login: $e');
      rethrow;
    }
  }

  Future<void> signUp(String email, String password, String role, {VoidCallback? onSuccess}) async {
    try {
      // TODO: Implement actual sign-up logic (e.g., Firebase Authentication)
      // Upon successful sign-up:
      // 1. Create the user in your authentication system.
      // 2. Store additional user data, including the role, in your database (e.g., Firestore).
      // 3. Update the _currentUser with the newly created user object.

      // Simulate successful sign-up and setting user role
      // Use the fromRoleString factory constructor to create User
      _currentUser = User.fromRoleString(id: DateTime.now().toString(), name: email, roleString: role);

      notifyListeners();
      if (onSuccess != null) {
        onSuccess();
      }
    } catch (e) {
      print('Error during sign-up: $e');
      rethrow;
    }
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
    // TODO: Implement actual logout logic (e.g., Firebase sign out)
  }
}
