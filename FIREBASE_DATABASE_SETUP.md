# 🔥 Firebase Database Setup Guide for DIT Training Center LMS

## 📋 **Prerequisites**
- Firebase project created: `dit-training-center`
- Firestore Database enabled
- Firebase Storage enabled
- Authentication enabled

## 🗄️ **Step 1: Enable Firestore Database**

1. **Go to Firebase Console** → `dit-training-center` project
2. **Click "Firestore Database"** in left sidebar
3. **Click "Create database"**
4. **Choose security mode**: "Start in test mode" (for development)
5. **Select location**: Choose closest to your users
6. **Click "Done"**

## 📁 **Step 2: Create Collections**

### **2.1 Users Collection**
- **Collection ID**: `users`
- **Document ID**: Auto-generated (user UID from Firebase Auth)
- **Fields**: See schema below

### **2.2 Courses Collection**
- **Collection ID**: `courses`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.3 Enrollments Collection**
- **Collection ID**: `enrollments`
- **Document ID**: `{studentId}_{courseId}` (composite key)
- **Fields**: See schema below

### **2.4 Assignments Collection**
- **Collection ID**: `assignments`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.5 Submissions Collection**
- **Collection ID**: `submissions`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.6 Grades Collection**
- **Collection ID**: `grades`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.7 Course Materials Collection**
- **Collection ID**: `courseMaterials`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.8 Lectures Collection**
- **Collection ID**: `lectures`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.9 Notifications Collection**
- **Collection ID**: `notifications`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.10 Chat Conversations Collection**
- **Collection ID**: `conversations`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.11 Messages Subcollection**
- **Collection ID**: `conversations/{conversationId}/messages`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.12 Announcements Collection**
- **Collection ID**: `announcements`
- **Document ID**: Auto-generated
- **Fields**: See schema below

### **2.13 Academic Stats Collection**
- **Collection ID**: `academicStats`
- **Document ID**: User UID
- **Fields**: See schema below

## 🔐 **Step 3: Deploy Security Rules**

### **3.1 Firestore Rules**
1. **Copy the content** from `firestore.rules`
2. **Go to Firestore Database** → **Rules** tab
3. **Replace existing rules** with the new ones
4. **Click "Publish"**

### **3.2 Storage Rules**
1. **Copy the content** from `storage.rules`
2. **Go to Storage** → **Rules** tab
3. **Replace existing rules** with the new ones
4. **Click "Publish"**

## 📊 **Step 4: Create Required Indexes**

### **4.1 Composite Indexes**
Create these indexes in Firestore Database → **Indexes** tab:

1. **Courses Collection**
   - Fields: `instructorId` (Ascending) + `isActive` (Ascending) + `createdAt` (Descending)

2. **Assignments Collection**
   - Fields: `courseId` (Ascending) + `status` (Ascending) + `dueDate` (Ascending)

3. **Submissions Collection**
   - Fields: `assignmentId` (Ascending) + `submittedAt` (Descending)

4. **Enrollments Collection**
   - Fields: `studentId` (Ascending) + `status` (Ascending)

5. **Grades Collection**
   - Fields: `studentId` (Ascending) + `courseId` (Ascending) + `assignmentId` (Ascending)

6. **Notifications Collection**
   - Fields: `userId` (Ascending) + `isRead` (Ascending) + `createdAt` (Descending)

7. **Conversations Collection**
   - Fields: `participant1Id` (Ascending) + `updatedAt` (Descending)

## 🧪 **Step 5: Test Database Operations**

### **5.1 Test User Creation**
```dart
// Test creating a user profile
await FirebaseFirestore.instance.collection('users').doc(userId).set({
  'email': 'test@example.com',
  'name': 'Test User',
  'role': 'student',
  'createdAt': FieldValue.serverTimestamp(),
  'updatedAt': FieldValue.serverTimestamp(),
});
```

### **5.2 Test Course Creation**
```dart
// Test creating a course
await FirebaseFirestore.instance.collection('courses').add({
  'courseCode': 'CS101',
  'courseName': 'Introduction to Computer Science',
  'description': 'Basic computer science concepts',
  'instructorId': lecturerId,
  'instructorName': 'Dr. Smith',
  'isActive': true,
  'isPublished': true,
  'createdAt': FieldValue.serverTimestamp(),
});
```

## 🚨 **Important Notes**

### **Security Rules**
- Rules are set to **test mode** for development
- **Change to production rules** before going live
- **Test all CRUD operations** with different user roles

### **Performance**
- **Indexes are required** for complex queries
- **Monitor query performance** in Firebase Console
- **Use pagination** for large datasets

### **Data Validation**
- **Validate data** on the client side
- **Use Firestore triggers** for server-side validation
- **Implement proper error handling**

## 🔍 **Troubleshooting**

### **Common Issues**
1. **Permission denied**: Check security rules
2. **Missing indexes**: Create required composite indexes
3. **Query timeout**: Optimize queries and add indexes
4. **Storage quota**: Monitor usage in Firebase Console

### **Debug Steps**
1. **Check Firebase Console** for errors
2. **Verify security rules** are published
3. **Test with Firebase Console** directly
4. **Check client-side code** for proper authentication

## 📚 **Next Steps**

1. **Deploy security rules**
2. **Create required indexes**
3. **Test basic CRUD operations**
4. **Implement data validation**
5. **Monitor performance**
6. **Go live with production rules**

## 🆘 **Support**

If you encounter issues:
1. **Check Firebase Console** logs
2. **Verify security rules** syntax
3. **Test with simple queries** first
4. **Review Firebase documentation**

---

**Happy coding! 🚀**
