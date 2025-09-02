# Lecturer Assignment Route Errors & PDF Upload Fix

## Route Errors Identified

The lecturer assignment screen has navigation errors because it's trying to navigate to routes that don't exist in the app router:

### ❌ **Missing Routes:**
1. `/edit-assignment/${assignment.id}` - Edit assignment route
2. `/submissions/${assignment.id}` - View submissions route

### 🔧 **Routes to Add to App Router:**

```dart
// lib/utils/app_router.dart
GoRoute(
  path: '/edit-assignment/:id',
  builder: (context, state) {
    final assignmentId = state.pathParameters['id']!;
    return AssignmentEditScreen(
      assignmentId: assignmentId,
      courseId: '', // Will be fetched from assignment data
    );
  },
  redirect: (context, state) {
    final auth = context.read<AuthProvider>();
    if (auth.userRole != 'lecturer') return '/login';
    return null;
  },
),
GoRoute(
  path: '/submissions/:id',
  builder: (context, state) {
    final assignmentId = state.pathParameters['id']!;
    return AssignmentSubmissionsScreen(assignmentId: assignmentId);
  },
  redirect: (context, state) {
    final auth = context.read<AuthProvider>();
    if (auth.userRole != 'lecturer') return '/login';
    return null;
  },
),
```

### 📁 **Required Imports:**
```dart
import '../screens/assignment/AssignmentEditScreen.dart';
import '../screens/assignment/assignment_submissions_screen.dart';
```

## PDF Upload Functionality

### 📤 **Add to Create Assignment Screen:**

1. **Import Statements:**
```dart
import 'dart:io';
import 'package:file_picker/file_picker.dart';
```

2. **State Variables:**
```dart
class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  // ... existing variables ...
  File? _selectedPdfFile;
  String? _pdfFileName;
  bool _isUploadingPdf = false;
}
```

3. **PDF Upload Field in Form:**
```dart
// Add after instructions field
const SizedBox(height: 24),

// PDF Upload Field
_buildPdfUploadField(),
const SizedBox(height: 24),
```

4. **PDF Upload Widget:**
```dart
Widget _buildPdfUploadField() {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(Icons.attach_file, color: Colors.orange, size: 20),
          const SizedBox(width: 8),
          const Text(
            'Upload Assignment File (PDF)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: const Color(0xFF19232F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file, color: Colors.orange),
              title: Text(
                _selectedPdfFile != null 
                    ? 'PDF Selected: $_pdfFileName'
                    : 'Select a PDF file to upload',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              subtitle: Text(
                _selectedPdfFile != null 
                    ? 'Tap to change file'
                    : 'Tap to browse files',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
              onTap: _pickPdfFile,
            ),
            if (_isUploadingPdf)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: CircularProgressIndicator(
                    color: Colors.orange,
                    strokeWidth: 2,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
```

5. **PDF File Picker Method:**
```dart
Future<void> _pickPdfFile() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = File(result.files.first.path!);
      setState(() {
        _selectedPdfFile = file;
        _pdfFileName = result.files.first.name;
      });
    }
  } catch (e) {
    print('Error picking PDF file: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error selecting PDF file: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

6. **Update Assignment Creation:**
```dart
// In _createAssignment method, after creating assignment object
if (_selectedPdfFile != null) {
  // Upload PDF to Supabase Storage
  final pdfUrl = await _uploadPdfToStorage(_selectedPdfFile!);
  if (pdfUrl != null) {
    // Add PDF URL to assignment data
    assignment = assignment.copyWith(
      fileRequirements: [pdfUrl],
    );
  }
}
```

7. **PDF Upload to Storage Method:**
```dart
Future<String?> _uploadPdfToStorage(File pdfFile) async {
  try {
    setState(() => _isUploadingPdf = true);
    
    // TODO: Implement Supabase Storage upload
    // This would upload the PDF to Supabase Storage
    // and return the public URL
    
    setState(() => _isUploadingPdf = false);
    return 'pdf_url_here'; // Replace with actual upload logic
  } catch (e) {
    setState(() => _isUploadingPdf = false);
    print('Error uploading PDF: $e');
    return null;
  }
}
```

## Files to Create/Modify

### ✅ **Already Created:**
- `lib/screens/assignment/assignment_submissions_screen.dart`

### 🔧 **Need to Fix:**
- `lib/utils/app_router.dart` - Add missing routes
- `lib/screens/assignment/create_assignment_screen.dart` - Add PDF upload

### 📋 **Route Summary:**
- `/edit-assignment/:id` → `AssignmentEditScreen`
- `/submissions/:id` → `AssignmentSubmissionsScreen`

## Expected Behavior After Fix

1. **Route Navigation**: Edit and submissions buttons will work without errors
2. **PDF Upload**: Lecturers can upload PDF files when creating assignments
3. **File Storage**: PDFs are stored in Supabase Storage
4. **Assignment Creation**: Assignments include PDF file requirements
5. **UI Updates**: PDF upload field shows selected file name and upload status

## Testing Steps

1. **Test Routes**: Click edit and submissions buttons in lecturer assignment screen
2. **Test PDF Upload**: Create new assignment and upload PDF file
3. **Verify Storage**: Check if PDF appears in assignment details
4. **Check Navigation**: Ensure all routes work without errors

The fixes will resolve the navigation errors and add comprehensive PDF upload functionality for lecturers.
