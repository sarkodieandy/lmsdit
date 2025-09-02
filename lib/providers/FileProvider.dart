// lib/providers/file_provider.dart
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:myapp/services/FileService.dart';
import 'package:open_filex/open_filex.dart'; // ✅ For native file opening
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class FileProvider extends ChangeNotifier {
  final FileService _service = FileService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Preview PDF file inside the app
  Future<void> previewFile(BuildContext context, String fileUrl) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      print('🔄 [FileProvider] Starting file preview...');
      
      // Check if it's a PDF file
      if (!fileUrl.toLowerCase().endsWith('.pdf')) {
        throw Exception('Only PDF files can be previewed in the app. Please download the file to view it.');
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            backgroundColor: const Color(0xFF0E1621),
            appBar: AppBar(
              backgroundColor: const Color(0xFF0E1621),
              title: const Text('File Preview', style: TextStyle(color: Colors.white)),
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            body: SfPdfViewer.network(fileUrl),
          ),
        ),
      );
      
      print('✅ [FileProvider] File preview completed');
    } catch (e) {
      print('❌ [FileProvider] File preview error: $e');
      _error = "Failed to preview file: $e";
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Download file and open using native apps
  Future<void> downloadFile(String fileUrl) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      print('🔄 [FileProvider] Starting file download...');
      
      // Get file size for user feedback
      final fileSize = await _service.getFileSize(fileUrl);
      final formattedSize = _service.formatFileSize(fileSize);
      
      print('📁 [FileProvider] File size: $formattedSize');
      
      final filePath = await _service.downloadFile(fileUrl);
      
      print('✅ [FileProvider] File downloaded successfully');
      
      // Open file with native app
      await OpenFilex.open(filePath);
      
      print('🚀 [FileProvider] File opened with native app');
    } catch (e) {
      print('❌ [FileProvider] File download error: $e');
      _error = "Error downloading file: $e";
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Get file information
  Future<Map<String, dynamic>?> getFileInfo(String fileUrl) async {
    try {
      final fileSize = await _service.getFileSize(fileUrl);
      final fileName = fileUrl.split('/').last;
      final fileExtension = fileName.split('.').last.toLowerCase();
      
      return {
        'name': fileName,
        'size': fileSize,
        'formattedSize': _service.formatFileSize(fileSize),
        'extension': fileExtension,
        'isPreviewable': fileExtension == 'pdf',
      };
    } catch (e) {
      print('❌ [FileProvider] Get file info error: $e');
      return null;
    }
  }
  
  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
  
  /// Check if file exists locally
  Future<bool> isFileDownloaded(String fileUrl) async {
    try {
      // This is a simplified check - in a real app you'd maintain a list of downloaded files
      final fileName = fileUrl.split('/').last;
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/$fileName';
      return await _service.fileExists(filePath);
    } catch (e) {
      return false;
    }
  }
}
