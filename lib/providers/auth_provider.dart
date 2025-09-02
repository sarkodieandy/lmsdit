import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/user_model.dart';
import '../services/auth_service.dart';
import 'dart:io';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _error;

  AuthProvider() {
    _isLoading = true; // Set loading to true initially
    _loadSession();
    // Listen to auth state changes
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      print('🔄 [AuthProvider] Auth state changed: ${data.event}');
      _handleAuthStateChange(data);
    });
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
      print('🔄 [AuthProvider] Starting session restoration...');
      _isLoading = true;
      _error = null;
      notifyListeners();

      final supabaseUser = Supabase.instance.client.auth.currentUser;

      if (supabaseUser != null) {
        print(
            '✅ [AuthProvider] Found existing Supabase user: ${supabaseUser.email}');

        // Check network connectivity first
        final isNetworkAvailable = await AuthService.testNetworkConnection();
        if (!isNetworkAvailable) {
          print(
              '⚠️ [AuthProvider] Network unavailable, cannot fetch user profile');
          _error =
              'Network connection unavailable. Please check your internet connection.';
          _isLoggedIn = false;
          _user = null;
          _isLoading = false;
          notifyListeners();
          return;
        }

        // Get user data from Supabase with retry mechanism
        Map<String, dynamic>? userData;
        int retryCount = 0;
        const maxRetries = 3;

        while (retryCount < maxRetries && userData == null) {
          try {
            userData = await AuthService.getUserProfile(supabaseUser.id);
            if (userData != null) {
              print(
                  '✅ [AuthProvider] User profile data retrieved on attempt ${retryCount + 1}');
              break;
            } else {
              // getUserProfile returned null, which means profile is missing
              // Don't retry - this will trigger the recovery logic below
              print(
                  '⚠️ [AuthProvider] User profile is missing, will attempt recovery');
              break;
            }
          } catch (e) {
            retryCount++;
            print('⚠️ [AuthProvider] Attempt $retryCount failed: $e');
            if (retryCount < maxRetries) {
              await Future.delayed(Duration(seconds: retryCount * 2));
            }
          }
        }

        if (userData != null) {
          print(
              '✅ [AuthProvider] User profile data retrieved: ${userData['full_name'] ?? userData['name']}');

          // Validate required fields
          final userId = supabaseUser.id;
          final userName = userData['full_name'] ?? userData['name'] ?? 'User';
          final userEmail = userData['email'] ?? supabaseUser.email ?? '';
          final userRole = userData['role'] ?? 'student';

          if (userId.isEmpty || userName.isEmpty || userEmail.isEmpty) {
            print(
                '❌ [AuthProvider] Invalid user data: userId=$userId, userName=$userName, userEmail=$userEmail');
            _error = 'Invalid user profile data. Please log in again.';
            _isLoggedIn = false;
            _user = null;
            _isLoading = false;
            notifyListeners();
            return;
          }

          _user = User(
            id: userId,
            name: userName,
            email: userEmail,
            role: userRole,
            avatarUrl: userData['profile_picture_url'],
            department: null, // Not in your schema
            studentId: null, // Not in your schema
            lecturerId: null, // Not in your schema
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          _isLoggedIn = true;
          print(
              '✅ [AuthProvider] Session restored successfully for user: ${_user?.name} (${_user?.role})');
        } else {
          print(
              '❌ [AuthProvider] User profile not found in database after $maxRetries attempts');

          // Attempt to recover the missing user profile
          print(
              '🔄 [AuthProvider] Attempting to recover missing user profile...');
          try {
            final recoveredProfile =
                await AuthService.recoverUserProfile(supabaseUser.id);
            if (recoveredProfile != null) {
              print('✅ [AuthProvider] User profile recovered successfully');

              // Use the recovered profile data
              final userId = supabaseUser.id;
              final userName = recoveredProfile['full_name'] ??
                  recoveredProfile['name'] ??
                  'User';
              final userEmail =
                  recoveredProfile['email'] ?? supabaseUser.email ?? '';
              final userRole = recoveredProfile['role'] ?? 'student';

              _user = User(
                id: userId,
                name: userName,
                email: userEmail,
                role: userRole,
                avatarUrl: recoveredProfile['profile_picture_url'],
                department: null, // Not in your schema
                studentId: null, // Not in your schema
                lecturerId: null, // Not in your schema
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              _isLoggedIn = true;
              _error = null;
              print(
                  '✅ [AuthProvider] Session restored with recovered profile for user: ${_user?.name} (${_user?.role})');
            } else {
              print('❌ [AuthProvider] Profile recovery failed');
              _error =
                  'User profile not found and recovery failed. Please log in again.';
              _isLoggedIn = false;
              _user = null;
            }
          } catch (recoveryError) {
            print('❌ [AuthProvider] Profile recovery error: $recoveryError');
            _error =
                'User profile not found and recovery failed. Please log in again.';
            _isLoggedIn = false;
            _user = null;
          }
        }
      } else {
        print('ℹ️ [AuthProvider] No existing Supabase user found');
        _isLoggedIn = false;
        _user = null;
      }
    } catch (e) {
      print('❌ [AuthProvider] Session restoration failed: $e');
      _error = 'Failed to restore session: $e';
      _isLoggedIn = false;
      _user = null;
    } finally {
      _isLoading = false; // Always set loading to false when done
      notifyListeners();
    }
  }

  /// ✅ Public method to retry session restoration
  Future<void> retrySessionRestoration() async {
    _error = null; // Clear any previous errors
    _isLoading = true;
    notifyListeners();
    await _loadSession();
  }

  /// ✅ Public method to manually attempt profile recovery
  Future<bool> attemptProfileRecovery() async {
    final supabaseUser = Supabase.instance.client.auth.currentUser;
    if (supabaseUser == null) {
      print('❌ [AuthProvider] Cannot recover profile - no auth user found');
      return false;
    }

    print(
        '🔄 [AuthProvider] Manually attempting profile recovery for user: ${supabaseUser.id}');
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final recoveredProfile =
          await AuthService.recoverUserProfile(supabaseUser.id);
      if (recoveredProfile != null) {
        print('✅ [AuthProvider] Manual profile recovery successful');

        // Use the recovered profile data
        final userId = supabaseUser.id;
        final userName =
            recoveredProfile['full_name'] ?? recoveredProfile['name'] ?? 'User';
        final userEmail = recoveredProfile['email'] ?? supabaseUser.email ?? '';
        final userRole = recoveredProfile['role'] ?? 'student';

        _user = User(
          id: userId,
          name: userName,
          email: userEmail,
          role: userRole,
          avatarUrl: recoveredProfile['profile_picture_url'],
          department: null, // Not in your schema
          studentId: null, // Not in your schema
          lecturerId: null, // Not in your schema
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        _isLoggedIn = true;
        _error = null;
        _isLoading = false;
        notifyListeners();

        print(
            '✅ [AuthProvider] Session restored with recovered profile for user: ${_user?.name} (${_user?.role})');
        return true;
      } else {
        print('❌ [AuthProvider] Manual profile recovery failed');
        _error = 'Profile recovery failed. Please try logging in again.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (recoveryError) {
      print('❌ [AuthProvider] Manual profile recovery error: $recoveryError');
      _error = 'Profile recovery failed: $recoveryError';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// ✅ Check if auto-login is available
  bool get canAutoLogin {
    final supabaseUser = Supabase.instance.client.auth.currentUser;
    return supabaseUser != null;
  }

  /// ✅ Get auto-login status for debugging
  Map<String, dynamic> get autoLoginStatus {
    final supabaseUser = Supabase.instance.client.auth.currentUser;
    return {
      'hasSupabaseUser': supabaseUser != null,
      'supabaseUserId': supabaseUser?.id,
      'supabaseUserEmail': supabaseUser?.email,
      'isLoggedIn': _isLoggedIn,
      'hasUserData': _user != null,
      'userRole': _user?.role,
      'isLoading': _isLoading,
      'hasError': _error != null,
      'error': _error,
    };
  }

  /// ✅ Handle authentication state changes
  void _handleAuthStateChange(AuthState data) {
    print('🔄 [AuthProvider] Auth event: ${data.event}');
    print('🔄 [AuthProvider] Session user: ${data.session?.user.email}');

    switch (data.event) {
      case AuthChangeEvent.signedIn:
        print('✅ [AuthProvider] User signed in, refreshing session...');
        if (data.session?.user != null) {
          _loadSession(); // Refresh user data
        }
        break;
      case AuthChangeEvent.signedOut:
        print('🚪 [AuthProvider] User signed out, clearing state...');
        _user = null;
        _isLoggedIn = false;
        _error = null;
        _isLoading = false;
        notifyListeners();
        break;
      case AuthChangeEvent.tokenRefreshed:
        print('🔄 [AuthProvider] Token refreshed, refreshing session...');
        if (data.session?.user != null) {
          _loadSession(); // Refresh user data
        }
        break;
      default:
        print('🔄 [AuthProvider] Unhandled auth event: ${data.event}');
    }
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
        // Check network connectivity before fetching user profile
        final isNetworkAvailable = await AuthService.testNetworkConnection();
        if (!isNetworkAvailable) {
          print(
              '⚠️ [AuthProvider] Network unavailable during login, cannot fetch user profile');
          _error =
              'Network connection unavailable. Please check your internet connection.';
          _isLoggedIn = false;
          _user = null;
          return;
        }

        final userData = await AuthService.getUserProfile(response.user!.id);

        if (userData != null) {
          print('🔍 [AuthProvider] User data from database: $userData');
          print(
              '🔍 [AuthProvider] User role from database: ${userData['role']}');

          _user = User(
            id: response.user!.id,
            name: userData['full_name'] ?? 'User',
            email: userData['email'] ?? response.user!.email ?? '',
            role: userData['role'] ?? 'student',
            avatarUrl: userData['profile_picture_url'],
            department: null, // Not in your schema
            studentId: null, // Not in your schema
            lecturerId: null, // Not in your schema
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          print(
              '🔍 [AuthProvider] Created user object: ${_user?.id}, ${_user?.name}, ${_user?.role}');
          print('🔍 [AuthProvider] User role in object: ${_user?.role}');

          _isLoggedIn = true;
          print(
              '✅ [AuthProvider] Login successful for ${_user?.name} (${_user?.role})');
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
        profileImage: userData['profileImage'],
      );

      // Auto-login after signup
      await login(
        userData['email'],
        userData['password'],
        role: userData['role'],
      );
    } catch (e) {
      _error = e.toString();
      print('❌ [AuthProvider] Signup error: $e');

      // Re-throw the error so the UI can handle it appropriately
      rethrow;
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
          department: null, // Not in your schema
          studentId: null, // Not in your schema
          lecturerId: null, // Not in your schema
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

  /// Update user profile picture
  Future<void> updateProfilePicture(File profileImage) async {
    if (_user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final newAvatarUrl =
          await AuthService.updateProfilePicture(_user!.id, profileImage);

      if (newAvatarUrl != null) {
        // Update local user data with new avatar URL
        _user = _user!.copyWith(
          avatarUrl: newAvatarUrl,
          updatedAt: DateTime.now(),
        );
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// ✅ Public method to refresh session
  Future<void> refreshSession() async {
    print('🔄 [AuthProvider] Manually refreshing session...');
    await _loadSession();
  }

  /// ✅ Check if session is valid
  bool get hasValidSession {
    if (_user == null || !_isLoggedIn) return false;

    // Check if user has required fields
    if (_user!.id.isEmpty || _user!.email.isEmpty || _user!.role.isEmpty) {
      return false;
    }

    return true;
  }
}
