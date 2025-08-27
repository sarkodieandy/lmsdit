import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _error;

  AuthProvider() {
    _loadSession();
  }

  User? get user => _user;
  String? get userId => _user?.id;
  String? get userRole => _user?.role;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ✅ Helpers for role checks
  bool get isStudent => _user?.role == "student";
  bool get isLecturer => _user?.role == "lecturer";

  /// ✅ Auto-login if session exists
  Future<void> _loadSession() async {
    try {
      final supabaseUser = Supabase.instance.client.auth.currentUser;

      if (supabaseUser != null) {
        // Get user data from Supabase
        final userData = await AuthService.getUserProfile(supabaseUser.id);

        if (userData != null) {
          _user = User(
            id: supabaseUser.id,
            name: userData['name'] ?? 'User',
            email: userData['email'] ?? supabaseUser.email ?? '',
            role: userData['role'] ?? 'student',
            avatarUrl: userData['avatar_url'],
            department: userData['department'],
            studentId: userData['student_id'],
            lecturerId: userData['lecturer_id'],
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          _isLoggedIn = true;
        } else {
          _isLoggedIn = false;
          _user = null;
        }
      } else {
        _isLoggedIn = false;
        _user = null;
      }
    } catch (e) {
      _error = 'Failed to restore session: $e';
      _isLoggedIn = false;
    }
    notifyListeners();
  }

  Future<void> login(
    String email,
    String password, {
    required String role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await AuthService.signin(
        email: email,
        password: password,
      );

      if (response.user != null) {
        final userData = await AuthService.getUserProfile(response.user!.id);

        if (userData != null) {
          _user = User(
            id: response.user!.id,
            name: userData['name'] ?? 'User',
            email: userData['email'] ?? response.user!.email ?? '',
            role: userData['role'] ?? 'student',
            avatarUrl: userData['avatar_url'],
            department: userData['department'],
            studentId: userData['student_id'],
            lecturerId: userData['lecturer_id'],
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          _isLoggedIn = true;
        } else {
          throw Exception('User profile not found');
        }
      } else {
        throw Exception('Login failed');
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signup(Map<String, dynamic> userData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await AuthService.signup(
        email: userData['email'],
        password: userData['password'],
        name: userData['name'],
        role: userData['role'],
        studentId: userData['role'] == 'student' ? userData['studentId'] : null,
        lecturerId: userData['role'] == 'lecturer'
            ? userData['lecturerId']
            : null,
        department: userData['department'],
      );

      // Auto-login after signup
      await login(
        userData['email'],
        userData['password'],
        role: userData['role'],
      );
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await AuthService.signOut();
      _user = null;
      _isLoggedIn = false;
      _error = null;
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await AuthService.resetPassword(email);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    if (_user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      await AuthService.updateUserProfile(_user!.id, updates);

      // Update local user data by creating new User instance
      if (updates.containsKey('role')) {
        _user = User(
          id: _user!.id,
          name: _user!.name,
          email: _user!.email,
          role: updates['role'],
          avatarUrl: _user!.avatarUrl,
          department: _user!.department,
          studentId: _user!.studentId,
          lecturerId: _user!.lecturerId,
          createdAt: _user!.createdAt,
          updatedAt: DateTime.now(),
        );
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }
}
