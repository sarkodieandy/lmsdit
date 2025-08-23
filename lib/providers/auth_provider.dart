// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _error;

  final SharedPreferences prefs;
  final AuthService _authService = AuthService();

  AuthProvider(this.prefs) {
    _loadSession();
  }

  User? get user => _user;
  String? get userRole => _user?.role;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> _loadSession() async {
    final token = prefs.getString('auth_token');
    if (token != null && Supabase.instance.client.auth.currentSession != null) {
      try {
        final userData = await Supabase.instance.client
            .from('users')
            .select()
            .eq('id', Supabase.instance.client.auth.currentUser!.id)
            .single();
        _user = User(
          id: userData['id'],
          email: userData['email'],
          role: userData['role'],
        );
        _isLoggedIn = true;
        notifyListeners();
      } catch (e) {
        _error = 'Failed to load session: $e';
        notifyListeners();
      }
    }
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _authService.login(email, password);
      await prefs.setString('auth_token', response['token']);
      _user = response['user'];
      _isLoggedIn = true;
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
      await _authService.signup(userData);
      await login(userData['email'], userData['password']);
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
      await _authService.resetPassword(email);
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  void logout() async {
    await Supabase.instance.client.auth.signOut();
    prefs.remove('auth_token');
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }
}
