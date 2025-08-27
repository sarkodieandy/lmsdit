// lib/providers/file_provider.dart
import 'package:flutter/material.dart';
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

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('File Preview')),
            body: SfPdfViewer.network(fileUrl),
          ),
        ),
      );
    } catch (e) {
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

      final filePath = await _service.downloadFile(fileUrl);
      await OpenFilex.open(filePath);
    } catch (e) {
      _error = "Error downloading file: $e";
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
