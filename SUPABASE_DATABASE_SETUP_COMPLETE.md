# 🚀 Complete Supabase Database Setup Guide for LMS

## 📋 Overview
This guide will help you set up a complete, secure database for your LMS application using Supabase. The database includes comprehensive security features, Row Level Security (RLS), and proper data relationships.

## 🛠️ Prerequisites
- Supabase account and project
- Access to Supabase dashboard
- Basic knowledge of SQL

## 📊 Database Schema

### Core Tables
1. **users** - User profiles and authentication
2. **courses** - Course information and management
3. **enrollments** - Student course enrollments
4. **assignments** - Course assignments and tasks
5. **submissions** - Student assignment submissions
6. **grades** - Student grades and feedback
7. **chat_conversations** - Chat conversations
8. **chat_participants** - Chat participants
9. **chat_messages** - Individual chat messages
10. **notifications** - User notifications
11. **course_materials** - Course files and resources
12. **attendance** - Student attendance tracking

## 🔐 Security Features

### Row Level Security (RLS)
- **Enabled on all tables** for maximum security
- **User-specific access** to personal data
- **Role-based permissions** for lecturers and students
- **Course-based access control** for enrolled students

### Authentication
- **Supabase Auth integration** with custom user profiles
- **Automatic user creation** triggers
- **Secure session management**

## 📁 Storage Buckets

### Bucket Structure
1. **profile-pictures** - User profile images
2. **assignment-files** - Assignment attachments
3. **course-materials** - Course resources
4. **submission-files** - Student submissions

### Security Rules
- **User-specific access** to personal files
- **Role-based upload permissions**
- **File type and size validation**

## 🚀 Setup Instructions

### Step 1: Create Supabase Project
1. Go to [supabase.com](https://supabase.com)
2. Create new project
3. Note your project URL and anon key

### Step 2: Run Database Script
1. Open Supabase Dashboard
2. Go to SQL Editor
3. Copy and paste the contents of `complete_lms_database_setup_secure.sql`
4. Execute the script

### Step 3: Create Storage Buckets
1. Go to Storage in Supabase Dashboard
2. Create the following buckets:
   ```
   profile-pictures
   assignment-files
   course-materials
   submission-files
   ```
3. Set all buckets to public (RLS policies handle access control)

### Step 4: Apply Storage Rules
1. Go to Storage > Policies
2. Apply the policies from `storage.rules` file

### Step 5: Update Flutter Configuration
1. Update `lib/config/supabase_config.dart` with your project details
2. Update `lib/main.dart` with your Supabase credentials

## 🔧 Configuration Files

### Supabase Config (`lib/config/supabase_config.dart`)
- Project URL and API keys
- Storage bucket names
- File size limits
- Allowed file types
- Database table names

### Main App (`lib/main.dart`)
- Supabase initialization
- Provider setup
- Theme configuration

## 📱 Flutter Integration

### Authentication
```dart
// Sign up
final response = await supabase.auth.signUp(
  email: email,
  password: password,
  data: {
    'full_name': fullName,
    'role': role,
  },
);

// Sign in
final response = await supabase.auth.signInWithPassword(
  email: email,
  password: password,
);
```

### Database Operations
```dart
// Get user profile
final user = await supabase
  .from('users')
  .select()
  .eq('id', userId)
  .single();

// Create course
final course = await supabase
  .from('courses')
  .insert({
    'title': title,
    'code': code,
    'lecturer_id': lecturerId,
  })
  .select()
  .single();
```

### File Upload
```dart
// Upload profile picture
final file = File(filePath);
final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}';
final response = await supabase.storage
  .from('profile-pictures')
  .upload(fileName, file);

// Get public URL
final url = supabase.storage
  .from('profile-pictures')
  .getPublicUrl(fileName);
```

## 🔒 Security Best Practices

### Database Security
- **RLS enabled** on all tables
- **User-specific policies** for data access
- **Role-based permissions** for different user types
- **Input validation** and sanitization

### Storage Security
- **Bucket-level access control**
- **File type validation**
- **Size limits** enforcement
- **User-specific file access**

### Application Security
- **Environment variables** for sensitive data
- **Input validation** on all forms
- **Error handling** without information leakage
- **Session management** with proper timeouts

## 🧪 Testing

### Test Users
The setup script creates sample users:
- **Admin**: admin@lms.com
- **Lecturer**: lecturer@lms.com  
- **Student**: student@lms.com

### Test Data
- Sample course: "Introduction to Programming"
- Sample enrollment for testing

## 📝 Environment Variables

Create a `.env` file in your project root:
```env
SUPABASE_URL=your_project_url
SUPABASE_ANON_KEY=your_anon_key
```

## 🚨 Troubleshooting

### Common Issues
1. **RLS Policy Errors**: Check user roles and permissions
2. **Storage Access Denied**: Verify bucket policies
3. **Authentication Issues**: Check user creation triggers
4. **Database Connection**: Verify project URL and keys

### Debug Mode
Enable debug logging in `SupabaseConfig.isDebugMode`

## 📚 Additional Resources

- [Supabase Documentation](https://supabase.com/docs)
- [Flutter Supabase Package](https://pub.dev/packages/supabase_flutter)
- [Row Level Security Guide](https://supabase.com/docs/guides/auth/row-level-security)

## ✅ Verification Checklist

- [ ] Database tables created successfully
- [ ] RLS policies applied
- [ ] Storage buckets created
- [ ] Storage policies applied
- [ ] Flutter app connects to Supabase
- [ ] Authentication works
- [ ] File uploads work
- [ ] Database operations work
- [ ] Security policies enforced

## 🎯 Next Steps

1. **Test all functionality** with sample data
2. **Customize policies** based on your needs
3. **Add additional features** like notifications
4. **Implement real-time features** with Supabase Realtime
5. **Set up monitoring** and logging

---

**🎉 Congratulations!** Your secure LMS database is now set up and ready to use.
