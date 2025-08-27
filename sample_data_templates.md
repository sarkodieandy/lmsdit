# 📊 Sample Data Templates for DIT Training Center LMS

## 👥 **Users Collection Samples**

### **Student User**
```json
{
  "email": "student@dit.edu.gh",
  "name": "Kwame Asante",
  "role": "student",
  "profileImage": "",
  "phoneNumber": "+233 24 123 4567",
  "department": "Computer Science",
  "studentId": "CS2024001",
  "createdAt": "2024-01-15T10:00:00Z",
  "updatedAt": "2024-01-15T10:00:00Z",
  "lastLoginAt": "2024-01-20T14:30:00Z",
  "isActive": true,
  "preferences": {
    "theme": "dark",
    "notifications": true,
    "language": "en"
  }
}
```

### **Lecturer User**
```json
{
  "email": "lecturer@dit.edu.gh",
  "name": "Dr. Sarah Mensah",
  "role": "lecturer",
  "profileImage": "",
  "phoneNumber": "+233 20 987 6543",
  "department": "Computer Science",
  "employeeId": "LEC2024001",
  "createdAt": "2024-01-10T09:00:00Z",
  "updatedAt": "2024-01-10T09:00:00Z",
  "lastLoginAt": "2024-01-20T15:45:00Z",
  "isActive": true,
  "preferences": {
    "theme": "light",
    "notifications": true,
    "language": "en"
  }
}
```

## 📚 **Courses Collection Samples**

### **Computer Science Course**
```json
{
  "courseCode": "CS101",
  "courseName": "Introduction to Computer Science",
  "description": "Fundamental concepts of computer science including algorithms, data structures, and programming principles.",
  "instructorId": "lecturer_uid_here",
  "instructorName": "Dr. Sarah Mensah",
  "credits": 3,
  "semester": "Fall 2024",
  "academicYear": "2024-2025",
  "maxStudents": 50,
  "enrolledStudents": ["student_uid_1", "student_uid_2"],
  "courseMaterials": ["material_uid_1", "material_uid_2"],
  "assignments": ["assignment_uid_1", "assignment_uid_2"],
  "isActive": true,
  "isPublished": true,
  "createdAt": "2024-01-15T10:00:00Z",
  "updatedAt": "2024-01-15T10:00:00Z",
  "startDate": "2024-09-01T00:00:00Z",
  "endDate": "2024-12-15T00:00:00Z",
  "schedule": {
    "days": ["Monday", "Wednesday"],
    "time": "10:00 AM - 11:30 AM",
    "room": "Room 101"
  }
}
```

### **Mathematics Course**
```json
{
  "courseCode": "MATH201",
  "courseName": "Advanced Calculus",
  "description": "Advanced topics in calculus including multivariable calculus and vector analysis.",
  "instructorId": "lecturer_uid_here",
  "instructorName": "Dr. John Addo",
  "credits": 4,
  "semester": "Fall 2024",
  "academicYear": "2024-2025",
  "maxStudents": 30,
  "enrolledStudents": ["student_uid_1"],
  "courseMaterials": ["material_uid_3"],
  "assignments": ["assignment_uid_3"],
  "isActive": true,
  "isPublished": true,
  "createdAt": "2024-01-16T11:00:00Z",
  "updatedAt": "2024-01-16T11:00:00Z",
  "startDate": "2024-09-01T00:00:00Z",
  "endDate": "2024-12-15T00:00:00Z",
  "schedule": {
    "days": ["Tuesday", "Thursday"],
    "time": "2:00 PM - 3:30 PM",
    "room": "Room 205"
  }
}
```

## 📝 **Assignments Collection Samples**

### **Programming Assignment**
```json
{
  "title": "Implement a Binary Search Tree",
  "description": "Create a complete implementation of a Binary Search Tree data structure with insertion, deletion, and search operations.",
  "courseId": "course_uid_here",
  "courseName": "Introduction to Computer Science",
  "instructorId": "lecturer_uid_here",
  "dueDate": "2024-02-15T23:59:59Z",
  "maxScore": 100,
  "totalPoints": 100,
  "type": "assignment",
  "status": "published",
  "isGroupAssignment": false,
  "maxGroupSize": 1,
  "attachments": [
    {
      "name": "BST_Requirements.pdf",
      "url": "https://storage.googleapis.com/...",
      "type": "application/pdf"
    }
  ],
  "rubric": [
    {
      "criteria": "Correct Implementation",
      "points": 40,
      "description": "BST operations work correctly"
    },
    {
      "criteria": "Code Quality",
      "points": 30,
      "description": "Clean, readable, and well-documented code"
    },
    {
      "criteria": "Testing",
      "points": 20,
      "description": "Comprehensive test cases"
    },
    {
      "criteria": "Documentation",
      "points": 10,
      "description": "Clear README and comments"
    }
  ],
  "submissions": ["submission_uid_1", "submission_uid_2"],
  "createdAt": "2024-01-20T10:00:00Z",
  "updatedAt": "2024-01-20T10:00:00Z",
  "publishedAt": "2024-01-20T10:00:00Z"
}
```

## 📤 **Submissions Collection Samples**

### **Student Submission**
```json
{
  "assignmentId": "assignment_uid_here",
  "studentId": "student_uid_here",
  "studentName": "Kwame Asante",
  "courseId": "course_uid_here",
  "submittedAt": "2024-02-14T22:30:00Z",
  "dueDate": "2024-02-15T23:59:59Z",
  "status": "on-time",
  "score": 85,
  "maxScore": 100,
  "percentage": 85.0,
  "grade": "B",
  "feedback": "Good implementation, but could improve error handling and add more test cases.",
  "attachments": [
    {
      "name": "BST_Implementation.py",
      "url": "https://storage.googleapis.com/...",
      "type": "text/x-python",
      "size": 2048
    },
    {
      "name": "README.md",
      "url": "https://storage.googleapis.com/...",
      "type": "text/markdown",
      "size": 1024
    }
  ],
  "isGraded": true,
  "gradedAt": "2024-02-16T14:00:00Z",
  "gradedBy": "lecturer_uid_here",
  "comments": [
    {
      "comment": "Consider adding input validation",
      "authorId": "lecturer_uid_here",
      "authorName": "Dr. Sarah Mensah",
      "timestamp": "2024-02-16T14:00:00Z"
    }
  ]
}
```

## 📊 **Grades Collection Samples**

### **Assignment Grade**
```json
{
  "studentId": "student_uid_here",
  "courseId": "course_uid_here",
  "assignmentId": "assignment_uid_here",
  "score": 85,
  "maxScore": 100,
  "percentage": 85.0,
  "letterGrade": "B",
  "gpa": 3.0,
  "feedback": "Excellent work on the core implementation. Areas for improvement: error handling and test coverage.",
  "gradedBy": "lecturer_uid_here",
  "gradedAt": "2024-02-16T14:00:00Z",
  "isFinal": true
}
```

## 📚 **Course Materials Collection Samples**

### **Lecture Notes**
```json
{
  "courseId": "course_uid_here",
  "title": "Binary Search Trees - Lecture Notes",
  "description": "Comprehensive notes covering BST concepts, implementation, and examples.",
  "type": "document",
  "url": "https://storage.googleapis.com/...",
  "fileSize": 2048576,
  "fileType": "application/pdf",
  "uploadedBy": "lecturer_uid_here",
  "uploadedAt": "2024-01-22T10:00:00Z",
  "isPublic": true,
  "downloads": 45,
  "tags": ["data structures", "trees", "algorithms"]
}
```

### **Video Lecture**
```json
{
  "courseId": "course_uid_here",
  "title": "BST Implementation Walkthrough",
  "description": "Step-by-step video demonstration of implementing a Binary Search Tree.",
  "type": "video",
  "url": "https://storage.googleapis.com/...",
  "fileSize": 52428800,
  "fileType": "video/mp4",
  "uploadedBy": "lecturer_uid_here",
  "uploadedAt": "2024-01-23T14:00:00Z",
  "isPublic": true,
  "downloads": 23,
  "tags": ["implementation", "walkthrough", "video"]
}
```

## 🎓 **Lectures Collection Samples**

### **In-Person Lecture**
```json
{
  "courseId": "course_uid_here",
  "title": "Introduction to Binary Search Trees",
  "description": "First lecture covering the fundamentals of BST data structure.",
  "date": "2024-01-25T00:00:00Z",
  "startTime": "2024-01-25T10:00:00Z",
  "endTime": "2024-01-25T11:30:00Z",
  "room": "Room 101",
  "instructorId": "lecturer_uid_here",
  "isOnline": false,
  "meetingLink": "",
  "recordingUrl": "",
  "attendance": ["student_uid_1", "student_uid_2"],
  "materials": ["material_uid_1"],
  "status": "completed"
}
```

### **Online Lecture**
```json
{
  "courseId": "course_uid_here",
  "title": "BST Implementation Q&A Session",
  "description": "Online Q&A session to address questions about BST implementation.",
  "date": "2024-01-30T00:00:00Z",
  "startTime": "2024-01-30T15:00:00Z",
  "endTime": "2024-01-30T16:00:00Z",
  "room": "",
  "instructorId": "lecturer_uid_here",
  "isOnline": true,
  "meetingLink": "https://meet.google.com/abc-defg-hij",
  "recordingUrl": "https://storage.googleapis.com/...",
  "attendance": ["student_uid_1", "student_uid_2"],
  "materials": ["material_uid_2"],
  "status": "scheduled"
}
```

## 🔔 **Notifications Collection Samples**

### **Assignment Reminder**
```json
{
  "userId": "student_uid_here",
  "title": "Assignment Due Tomorrow",
  "message": "Your BST Implementation assignment is due tomorrow at 11:59 PM.",
  "type": "reminder",
  "relatedId": "assignment_uid_here",
  "isRead": false,
  "createdAt": "2024-02-14T10:00:00Z",
  "readAt": null,
  "priority": "high",
  "actionUrl": "/assignments/assignment_uid_here"
}
```

### **Grade Notification**
```json
{
  "userId": "student_uid_here",
  "title": "Grade Posted",
  "message": "Your grade for BST Implementation has been posted. You scored 85/100 (B).",
  "type": "grade",
  "relatedId": "assignment_uid_here",
  "isRead": false,
  "createdAt": "2024-02-16T14:00:00Z",
  "readAt": null,
  "priority": "medium",
  "actionUrl": "/grades/grade_uid_here"
}
```

## 💬 **Chat Conversations Collection Samples**

### **Student-Lecturer Chat**
```json
{
  "participant1Id": "student_uid_here",
  "participant2Id": "lecturer_uid_here",
  "participant1Name": "Kwame Asante",
  "participant2Name": "Dr. Sarah Mensah",
  "participant1Role": "student",
  "participant2Role": "lecturer",
  "courseId": "course_uid_here",
  "courseName": "Introduction to Computer Science",
  "lastMessage": "Thank you for the clarification!",
  "lastMessageTime": "2024-01-24T16:30:00Z",
  "lastMessageSenderId": "student_uid_here",
  "unreadCount": 0,
  "hasUnreadMessages": false,
  "createdAt": "2024-01-20T10:00:00Z",
  "updatedAt": "2024-01-24T16:30:00Z"
}
```

## 📢 **Announcements Collection Samples**

### **Course Announcement**
```json
{
  "title": "Assignment Extension",
  "content": "Due to technical difficulties, the BST Implementation assignment deadline has been extended to February 16th, 11:59 PM.",
  "authorId": "lecturer_uid_here",
  "authorName": "Dr. Sarah Mensah",
  "courseId": "course_uid_here",
  "targetAudience": "course-specific",
  "priority": "high",
  "isPublished": true,
  "publishedAt": "2024-01-28T10:00:00Z",
  "expiresAt": "2024-02-20T00:00:00Z",
  "attachments": [],
  "readBy": ["student_uid_1", "student_uid_2"],
  "createdAt": "2024-01-28T10:00:00Z",
  "updatedAt": "2024-01-28T10:00:00Z"
}
```

### **General Announcement**
```json
{
  "title": "Campus Maintenance Notice",
  "content": "Scheduled maintenance will occur this weekend. Some services may be temporarily unavailable.",
  "authorId": "admin_uid_here",
  "authorName": "System Administrator",
  "courseId": "",
  "targetAudience": "all",
  "priority": "medium",
  "isPublished": true,
  "publishedAt": "2024-01-25T09:00:00Z",
  "expiresAt": "2024-01-30T00:00:00Z",
  "attachments": [],
  "readBy": ["student_uid_1", "lecturer_uid_here"],
  "createdAt": "2024-01-25T09:00:00Z",
  "updatedAt": "2024-01-25T09:00:00Z"
}
```

## 📈 **Academic Stats Collection Samples**

### **Student Academic Stats**
```json
{
  "totalCourses": 2,
  "completedCourses": 0,
  "currentGPA": 3.0,
  "totalCredits": 7,
  "assignmentsSubmitted": 1,
  "assignmentsPending": 2,
  "averageScore": 85.0,
  "attendanceRate": 90.0,
  "lastUpdated": "2024-01-25T16:00:00Z",
  "semesterStats": [
    {
      "semester": "Fall 2024",
      "gpa": 3.0,
      "credits": 7,
      "courses": 2
    }
  ]
}
```

## 🧪 **Testing Instructions**

### **1. Create Test Users**
1. **Sign up** with different email addresses
2. **Verify user profiles** are created in Firestore
3. **Check role assignments** (student/lecturer)

### **2. Test Course Creation**
1. **Login as lecturer**
2. **Create a new course**
3. **Verify course appears** in courses collection

### **3. Test Assignment Creation**
1. **Login as lecturer**
2. **Create assignment** for a course
3. **Verify assignment** appears in assignments collection

### **4. Test Student Enrollment**
1. **Login as student**
2. **Enroll in a course**
3. **Verify enrollment** appears in enrollments collection

### **5. Test Assignment Submission**
1. **Login as student**
2. **Submit assignment**
3. **Verify submission** appears in submissions collection

### **6. Test Grading**
1. **Login as lecturer**
2. **Grade a submission**
3. **Verify grade** appears in grades collection

---

**Use these templates to populate your database and test all functionality! 🚀**
