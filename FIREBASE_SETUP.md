# Firebase Setup Guide

This project has been configured to use Firebase instead of Supabase. Follow these steps to set up Firebase for your project.

## 1. Create a Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project" or "Add project"
3. Enter a project name (e.g., "LMS App")
4. Choose whether to enable Google Analytics (optional)
5. Click "Create project"

## 2. Enable Authentication

1. In your Firebase project, go to "Authentication" in the left sidebar
2. Click "Get started"
3. Go to the "Sign-in method" tab
4. Enable "Email/Password" authentication
5. Click "Save"

## 3. Create Firestore Database

1. Go to "Firestore Database" in the left sidebar
2. Click "Create database"
3. Choose "Start in test mode" for development (you can secure it later)
4. Select a location for your database
5. Click "Done"

## 4. Set up Storage

1. Go to "Storage" in the left sidebar
2. Click "Get started"
3. Choose "Start in test mode" for development
4. Select a location for your storage
5. Click "Done"

## 5. Configure Android App

1. In your Firebase project, click the gear icon next to "Project Overview"
2. Select "Project settings"
3. Scroll down to "Your apps" section
4. Click the Android icon to add an Android app
5. Enter your package name: `com.example.myapp`
6. Enter app nickname (optional)
7. Click "Register app"
8. Download the `google-services.json` file
9. Replace the placeholder `android/app/google-services.json` file with the downloaded one

## 6. Configure iOS App (if needed)

1. In the same project settings, click the iOS icon to add an iOS app
2. Enter your bundle ID
3. Enter app nickname (optional)
4. Click "Register app"
5. Download the `GoogleService-Info.plist` file
6. Add it to your iOS project

## 7. Set up Firestore Collections

Create the following collections in your Firestore database:

### users
- Document ID: auto-generated
- Fields:
  - `email` (string)
  - `name` (string)
  - `role` (string: "student" or "lecturer")
  - `createdAt` (timestamp)
  - `updatedAt` (timestamp)

### academic_stats
- Document ID: user ID
- Fields:
  - `overall_progress` (number)
  - `attendance` (number)
  - `credits_earned` (number)
  - `credits_total` (number)
  - `streak` (number)
  - `gpa` (number)
  - `courses_in_progress` (number)
  - `assignments_due_soon` (number)
  - `createdAt` (timestamp)
  - `updatedAt` (timestamp)

### courses
- Document ID: auto-generated
- Fields:
  - `code` (string)
  - `name` (string)
  - `description` (string)
  - `instructor` (string)
  - `credits` (number)
  - `duration` (string)
  - `schedule` (string)
  - `room` (string)
  - `enrollment` (number)
  - `capacity` (number)
  - `studentIds` (array of strings)

### enrollments
- Document ID: auto-generated
- Fields:
  - `studentId` (string)
  - `courseId` (string)
  - `enrolledAt` (timestamp)

### assignments
- Document ID: auto-generated
- Fields:
  - `courseId` (string)
  - `title` (string)
  - `description` (string)
  - `instructions` (string)
  - `deadline` (timestamp)
  - `maxScore` (number)
  - `status` (string)
  - `studentId` (string, for student assignments)
  - `lecturerId` (string, for lecturer assignments)
  - `createdAt` (timestamp)
  - `updatedAt` (timestamp)

### submissions
- Document ID: auto-generated
- Fields:
  - `assignmentId` (string)
  - `studentId` (string)
  - `fileName` (string)
  - `fileUrl` (string)
  - `submittedAt` (timestamp)
  - `status` (string)

### notifications
- Document ID: auto-generated
- Fields:
  - `userId` (string)
  - `title` (string)
  - `content` (string)
  - `type` (string)
  - `assignmentId` (string, optional)
  - `isRead` (boolean)
  - `createdAt` (timestamp)

### grades
- Document ID: auto-generated
- Fields:
  - `studentId` (string)
  - `lecturerId` (string)
  - `assignmentId` (string)
  - `score` (number)
  - `feedback` (string)
  - `createdAt` (timestamp)

## 8. Security Rules

### Firestore Security Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own profile
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Users can read their own academic stats
    match /academic_stats/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Students can read courses they're enrolled in
    match /courses/{courseId} {
      allow read: if request.auth != null && 
        (resource.data.studentIds[request.auth.uid] != null);
    }
    
    // Students can read their own assignments
    match /assignments/{assignmentId} {
      allow read: if request.auth != null && 
        (resource.data.studentId == request.auth.uid || 
         resource.data.lecturerId == request.auth.uid);
    }
    
    // Lecturers can create/edit/delete assignments
    match /assignments/{assignmentId} {
      allow write: if request.auth != null && 
        resource.data.lecturerId == request.auth.uid;
    }
    
    // Students can read their own submissions
    match /submissions/{submissionId} {
      allow read, write: if request.auth != null && 
        resource.data.studentId == request.auth.uid;
    }
    
    // Users can read their own notifications
    match /notifications/{notificationId} {
      allow read, write: if request.auth != null && 
        resource.data.userId == request.auth.uid;
    }
    
    // Users can read their own grades
    match /grades/{gradeId} {
      allow read: if request.auth != null && 
        (resource.data.studentId == request.auth.uid || 
         resource.data.lecturerId == request.auth.uid);
    }
  }
}
```

### Storage Security Rules
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Students can upload submissions
    match /submissions/{assignmentId}/{studentId}/{fileName} {
      allow read, write: if request.auth != null && 
        request.auth.uid == studentId;
    }
  }
}
```

## 9. Test the Setup

1. Run `flutter pub get` to install Firebase dependencies
2. Build and run your app
3. Try to sign up a new user
4. Check if the user appears in your Firestore database
5. Test authentication and data retrieval

## 10. Troubleshooting

### Common Issues:

1. **"No Firebase App '[DEFAULT]' has been created"**
   - Make sure `google-services.json` is in the correct location
   - Verify Firebase initialization in `main.dart`

2. **Authentication errors**
   - Check if Email/Password auth is enabled in Firebase Console
   - Verify your app's package name matches the one in Firebase

3. **Permission denied errors**
   - Check your Firestore security rules
   - Ensure your app is properly authenticated

4. **Storage upload failures**
   - Check Storage security rules
   - Verify Storage is enabled in Firebase Console

## 11. Production Considerations

Before deploying to production:

1. Update security rules to be more restrictive
2. Enable proper authentication methods
3. Set up proper indexes for Firestore queries
4. Configure proper CORS settings for web
5. Set up monitoring and analytics
6. Review and optimize your data structure

## 12. Additional Resources

- [Firebase Flutter Documentation](https://firebase.flutter.dev/)
- [Firestore Documentation](https://firebase.google.com/docs/firestore)
- [Firebase Storage Documentation](https://firebase.google.com/docs/storage)
- [Firebase Authentication Documentation](https://firebase.google.com/docs/auth)
