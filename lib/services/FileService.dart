// lib/services/file_service.dart
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FileService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  
  /// Download a file from Supabase Storage
  Future<String> downloadFile(String fileUrl) async {
    try {
      print('🔄 [FileService] Starting file download...');
      
      // Extract bucket and file path from URL
      final uri = Uri.parse(fileUrl);
      final pathSegments = uri.pathSegments;
      
      if (pathSegments.length < 3) {
        throw Exception('Invalid file URL format');
      }
      
      final bucketName = pathSegments[1]; // 'storage/v1/object/public/{bucket}/{path}'
      final filePath = pathSegments.sublist(2).join('/');
      
      print('📁 [FileService] Downloading from bucket: $bucketName, path: $filePath');
      
      // Get temporary directory for download
      final directory = await getTemporaryDirectory();
      final fileName = filePath.split('/').last;
      final localFilePath = '${directory.path}/$fileName';
      
      // Download file from Supabase Storage
      final fileBytes = await _supabase.storage
          .from(bucketName)
          .download(filePath);
      
      // Save file to local storage
      final file = File(localFilePath);
      await file.writeAsBytes(fileBytes);
      
      print('✅ [FileService] File downloaded successfully to: $localFilePath');
      
      return localFilePath;
    } catch (e) {
      print('❌ [FileService] Download error: $e');
      
      // Provide more specific error information
      if (e.toString().contains('network')) {
        throw Exception('Network error during download. Please check your connection.');
      } else if (e.toString().contains('storage')) {
        throw Exception('Storage service error. Please try again later.');
      } else if (e.toString().contains('permission')) {
        throw Exception('Permission denied. Please try again.');
      } else if (e.toString().contains('Invalid file URL')) {
        throw Exception('Invalid file URL. Please contact support.');
      } else {
        throw Exception('Download failed: $e');
      }
    }
  }
  
  /// Get file size from Supabase Storage
  Future<int> getFileSize(String fileUrl) async {
    try {
      final uri = Uri.parse(fileUrl);
      final pathSegments = uri.pathSegments;
      
      if (pathSegments.length < 3) {
        throw Exception('Invalid file URL format');
      }
      
      final bucketName = pathSegments[1];
      final filePath = pathSegments.sublist(2).join('/');
      
      final fileInfo = await _supabase.storage
          .from(bucketName)
          .list(path: filePath.split('/').sublist(0, filePath.split('/').length - 1).join('/'));
      
      final fileName = filePath.split('/').last;
      final file = fileInfo.firstWhere((f) => f.name == fileName);
      
      return file.metadata?['size'] ?? 0;
    } catch (e) {
      print('❌ [FileService] Get file size error: $e');
      return 0;
    }
  }
  
  /// Format file size for display
  String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  
  /// Check if file exists locally
  Future<bool> fileExists(String filePath) async {
    try {
      final file = File(filePath);
      return await file.exists();
    } catch (e) {
      return false;
    }
  }
  
  /// Delete local file
  Future<void> deleteLocalFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        print('🗑️ [FileService] Local file deleted: $filePath');
      }
    } catch (e) {
      print('❌ [FileService] Delete local file error: $e');
    }
  }
}
