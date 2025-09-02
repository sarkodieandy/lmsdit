import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static Future<AuthResponse> signup({
    required String email,
    required String password,
    required String name,
    required String role,
    File? profileImage,
  }) async {
    try {
      print('🔄 [AuthService] Starting signup for: $email with role: $role');

      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'role': role,
        },
      );

      if (response.user != null) {
        print(
            '✅ [AuthService] Auth signup successful for user: ${response.user!.id}');

        String? avatarUrl;
        if (profileImage != null) {
          try {
            print('🔄 [AuthService] Uploading profile image...');
            final filePath =
                '${response.user!.id}/${DateTime.now().millisecondsSinceEpoch}_${profileImage.path.split('/').last}';

            await _supabase.storage.from('user_avatars').upload(
                  filePath,
                  profileImage,
                );

            print('✅ [AuthService] File uploaded successfully');

            // Get public URL
            avatarUrl =
                _supabase.storage.from('user_avatars').getPublicUrl(filePath);

            print('🔗 [AuthService] Public URL generated: $avatarUrl');
          } catch (e) {
            print('❌ [AuthService] Profile image upload failed: $e');
            print(
                '⚠️ [AuthService] Continuing with signup without profile image');
            avatarUrl = null;
          }
        }

        // Insert user profile with correct database fields
        await _supabase.from('users').insert({
          'id': response.user!.id,
          'email': email,
          'full_name': name,
          'role': role,
          'profile_picture_url': avatarUrl,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        print('✅ [AuthService] User profile created in database');
      }

      return response;
    } catch (e) {
      print('❌ [AuthService] Signup error: $e');
      rethrow;
    }
  }

  static Future<AuthResponse> signin({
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

      return response;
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

  /// Test network connectivity to Supabase
  static Future<bool> testNetworkConnection() async {
    try {
      print('🌐 [AuthService] Testing network connection to Supabase...');

      // Simple ping to test connectivity
      final response = await _supabase
          .from('users')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 5));

      print('✅ [AuthService] Network connection test successful');
      return true;
    } catch (e) {
      print('❌ [AuthService] Network connection test failed: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    const int maxRetries = 3;
    const Duration retryDelay = Duration(seconds: 2);

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        print(
            '🔄 [AuthService] Getting user profile for ID: $userId (attempt $attempt/$maxRetries)');

        final response = await _supabase
            .from('users')
            .select()
            .eq('id', userId)
            .single()
            .timeout(const Duration(seconds: 10));

        print(
            '✅ [AuthService] User profile retrieved successfully: ${response['full_name'] ?? 'Unknown'}');
        return response;
      } catch (e) {
        print(
            '❌ [AuthService] Get user profile error (attempt $attempt/$maxRetries): $e');

        // Check if it's a "no rows" error specifically
        if (e.toString().contains('PGRST116') ||
            e.toString().contains('0 rows')) {
          print(
              '⚠️ [AuthService] User profile not found in database for user: $userId');
          print(
              '⚠️ [AuthService] This indicates a missing user profile - user may need to re-signup');
          return null; // Don't retry for missing profile errors
        }

        if (attempt == maxRetries) {
          print('❌ [AuthService] All retry attempts failed for user: $userId');
          return null;
        }

        // Wait before retrying
        print(
            '⏳ [AuthService] Waiting ${retryDelay.inSeconds}s before retry...');
        await Future.delayed(retryDelay);
      }
    }

    return null;
  }

  /// Attempt to recover a missing user profile by recreating it from auth data
  static Future<Map<String, dynamic>?> recoverUserProfile(String userId) async {
    try {
      print(
          '🔄 [AuthService] Attempting to recover missing user profile for: $userId');

      // Get current auth user
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null || currentUser.id != userId) {
        print(
            '❌ [AuthService] Cannot recover profile - no matching auth user found');
        return null;
      }

      // Check if user profile already exists (in case it was created between attempts)
      try {
        final existingProfile =
            await _supabase.from('users').select().eq('id', userId).single();
        print('✅ [AuthService] User profile now exists, returning it');
        return existingProfile;
      } catch (e) {
        // Profile still doesn't exist, continue with recovery
        print(
            '⚠️ [AuthService] User profile still missing, attempting recovery...');
      }

      // Try to determine the correct role by checking if this user was previously a lecturer
      String userRole = 'student'; // Default fallback

      try {
        // Check if there are any courses where this user is the lecturer
        final lecturerCourses = await _supabase
            .from('courses')
            .select('id')
            .eq('lecturer_id', userId)
            .limit(1);

        if (lecturerCourses.isNotEmpty) {
          userRole = 'lecturer';
          print(
              '🔍 [AuthService] Detected lecturer role from existing courses');
        }
      } catch (e) {
        print('⚠️ [AuthService] Could not check lecturer status: $e');
      }

      // Also check if there are any assignments created by this user
      if (userRole == 'student') {
        try {
          final lecturerAssignments = await _supabase
              .from('assignments')
              .select('id')
              .eq('lecturer_id', userId)
              .limit(1);

          if (lecturerAssignments.isNotEmpty) {
            userRole = 'lecturer';
            print(
                '🔍 [AuthService] Detected lecturer role from existing assignments');
          }
        } catch (e) {
          print(
              '⚠️ [AuthService] Could not check assignment lecturer status: $e');
        }
      }

      // Check userMetadata as last resort
      if (userRole == 'student' && currentUser.userMetadata?['role'] != null) {
        userRole = currentUser.userMetadata!['role']!;
        print('🔍 [AuthService] Using role from userMetadata: $userRole');
      }

      print('🎯 [AuthService] Determined user role: $userRole');

      // Create basic user profile from auth data with correct database fields
      final newProfile = {
        'id': userId,
        'email': currentUser.email,
        'full_name': currentUser.userMetadata?['full_name'] ?? 'Unknown User',
        'role': userRole,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      print('🔄 [AuthService] Creating recovery user profile: $newProfile');

      await _supabase.from('users').insert(newProfile);

      print('✅ [AuthService] User profile recovered successfully');
      return newProfile;
    } catch (e) {
      print('❌ [AuthService] Failed to recover user profile: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getUserProfileByEmail(
      String email) async {
    try {
      print('🔍 [AuthService] Getting user profile for email: $email');
      final response =
          await _supabase.from('users').select().eq('email', email).single();

      print(
          '✅ [AuthService] User profile by email retrieved: ${response['full_name']} (${response['role']})');
      return response;
    } catch (e) {
      print('❌ [AuthService] Get user profile by email error: $e');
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

  /// Update user profile picture
  static Future<String?> updateProfilePicture(
      String userId, File profileImage) async {
    try {
      print('🔄 [AuthService] Starting profile picture update...');

      final filePath =
          '$userId/${DateTime.now().millisecondsSinceEpoch}_${profileImage.path.split('/').last}';

      await _supabase.storage
          .from('user_avatars')
          .upload(filePath, profileImage);

      final publicUrl =
          _supabase.storage.from('user_avatars').getPublicUrl(filePath);

      // Update user profile with new picture URL
      await _supabase.from('users').update({
        'profile_picture_url': publicUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      print('✅ [AuthService] Profile picture updated successfully');
      return publicUrl;
    } catch (e) {
      print('❌ [AuthService] Profile picture update failed: $e');
      return null;
    }
  }
}
