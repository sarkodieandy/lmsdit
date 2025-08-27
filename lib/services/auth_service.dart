// lib/services/auth_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static User? get currentUser => _supabase.auth.currentUser;

  static String? get userId => _supabase.auth.currentUser?.id;

  static Future<UserCredential> signup({
    required String email,
    required String password,
    required String name,
    required String role,
    String? studentId,
    String? lecturerId,
    String? department,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _supabase.from('users').insert({
          'id': response.user!.id,
          'email': email,
          'name': name,
          'role': role,
          'student_id': studentId,
          'lecturer_id': lecturerId,
          'department': department,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      }

      return UserCredential(
        user: response.user,
        session: response.session,
      );
    } catch (e) {
      print('❌ [AuthService] Signup error: $e');
      rethrow;
    }
  }

  static Future<UserCredential> signin({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _supabase
            .from('users')
            .update({'updated_at': DateTime.now().toIso8601String()}).eq(
                'id', response.user!.id);
      }

      return UserCredential(
        user: response.user,
        session: response.session,
      );
    } catch (e) {
      print('❌ [AuthService] Signin error: $e');
      rethrow;
    }
  }

  static Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      print('❌ [AuthService] Reset password error: $e');
      rethrow;
    }
  }

  static Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      print('❌ [AuthService] Signout error: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response =
          await _supabase.from('users').select().eq('id', userId).single();

      return response;
    } catch (e) {
      print('❌ [AuthService] Get user profile error: $e');
      return null;
    }
  }

  static Future<void> updateUserProfile(
      String userId, Map<String, dynamic> updates) async {
    try {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _supabase.from('users').update(updates).eq('id', userId);
    } catch (e) {
      print('❌ [AuthService] Update user profile error: $e');
      rethrow;
    }
  }
}

class UserCredential {
  final User? user;
  final Session? session;

  UserCredential({this.user, this.session});
}
