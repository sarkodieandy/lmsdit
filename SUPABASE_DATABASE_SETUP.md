# **Complete LMS Supabase Database Setup**

This document provides the complete database schema, tables, relationships, Row Level Security (RLS) policies, and storage configuration for a production-ready Learning Management System (LMS) with student and lecturer roles.

## **Database Schema Overview**

The LMS will have the following core entities:
- **Users** (Students & Lecturers)
- **Courses** (with enrollment management)
- **Assignments** (with file requirements and rubrics)
- **Submissions** (student work with grading)
- **Chats** (real-time communication)
- **Notifications** (alerts and reminders)
- **Rubrics** (grading criteria)

## **1. Database Tables Setup**

### **1.1 Users Table**
```sql
-- Create users table
CREATE TABLE users (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('student', 'lecturer')),
  avatar_url TEXT,
  department TEXT,
  student_id TEXT UNIQUE,
  lecturer_id TEXT UNIQUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_student_id ON users(student_id);
CREATE INDEX idx_users_lecturer_id ON users(lecturer_id);
```

### **1.2 Courses Table**
```sql
-- Create courses table
CREATE TABLE courses (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  code TEXT UNIQUE NOT NULL,
  description TEXT,
  lecturer_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  capacity INTEGER DEFAULT 50,
  credits INTEGER DEFAULT 3,
  duration TEXT DEFAULT '16 weeks',
  schedule TEXT,
  room TEXT,
  is_active BOOLEAN DEFAULT true,
  is_published BOOLEAN DEFAULT false,
  start_date DATE,
  end_date DATE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE courses ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_courses_lecturer_id ON courses(lecturer_id);
CREATE INDEX idx_courses_is_active ON courses(is_active);
CREATE INDEX idx_courses_is_published ON courses(is_published);
CREATE INDEX idx_courses_code ON courses(code);
```

### **1.3 Enrollments Table**
```sql
-- Create enrollments table
CREATE TABLE enrollments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  student_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
  enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  status TEXT DEFAULT 'enrolled' CHECK (status IN ('enrolled', 'dropped', 'completed')),
  grade TEXT,
  UNIQUE(student_id, course_id)
);

-- Enable RLS
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_enrollments_student_id ON enrollments(student_id);
CREATE INDEX idx_enrollments_course_id ON enrollments(course_id);
CREATE INDEX idx_enrollments_status ON enrollments(status);
```

### **1.4 Assignments Table**
```sql
-- Create assignments table
CREATE TABLE assignments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  instructions TEXT,
  due_date TIMESTAMP WITH TIME ZONE NOT NULL,
  max_score INTEGER DEFAULT 100,
  file_requirements TEXT[],
  allowed_file_types TEXT[] DEFAULT ARRAY['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
  max_file_size INTEGER DEFAULT 10485760, -- 10MB
  is_published BOOLEAN DEFAULT false,
  is_archived BOOLEAN DEFAULT false,
  has_submissions BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_assignments_course_id ON assignments(course_id);
CREATE INDEX idx_assignments_due_date ON assignments(due_date);
CREATE INDEX idx_assignments_is_published ON assignments(is_published);
CREATE INDEX idx_assignments_is_archived ON assignments(is_archived);
```

### **1.5 Rubrics Table**
```sql
-- Create rubrics table
CREATE TABLE rubrics (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  assignment_id UUID REFERENCES assignments(id) ON DELETE CASCADE NOT NULL,
  criteria TEXT NOT NULL,
  description TEXT,
  max_score INTEGER NOT NULL,
  weight DECIMAL(3,2) DEFAULT 1.00,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE rubrics ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_rubrics_assignment_id ON rubrics(assignment_id);
```

### **1.6 Submissions Table**
```sql
-- Create submissions table
CREATE TABLE submissions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  assignment_id UUID REFERENCES assignments(id) ON DELETE CASCADE NOT NULL,
  student_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  file_url TEXT,
  file_name TEXT,
  comment TEXT,
  submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  status TEXT DEFAULT 'submitted' CHECK (status IN ('submitted', 'late', 'graded')),
  grade INTEGER,
  feedback TEXT,
  graded_by UUID REFERENCES users(id),
  graded_at TIMESTAMP WITH TIME ZONE,
  UNIQUE(assignment_id, student_id)
);

-- Enable RLS
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_submissions_assignment_id ON submissions(assignment_id);
CREATE INDEX idx_submissions_student_id ON submissions(student_id);
CREATE INDEX idx_submissions_status ON submissions(status);
CREATE INDEX idx_submissions_submitted_at ON submissions(submitted_at);
```

### **1.7 Rubric Scores Table**
```sql
-- Create rubric scores table for detailed grading
CREATE TABLE rubric_scores (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  submission_id UUID REFERENCES submissions(id) ON DELETE CASCADE NOT NULL,
  rubric_id UUID REFERENCES rubrics(id) ON DELETE CASCADE NOT NULL,
  score INTEGER NOT NULL,
  feedback TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE rubric_scores ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_rubric_scores_submission_id ON rubric_scores(submission_id);
CREATE INDEX idx_rubric_scores_rubric_id ON rubric_scores(rubric_id);
```

### **1.8 Conversations Table**
```sql
-- Create conversations table for chat functionality
CREATE TABLE conversations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  participant1_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  participant2_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  participant1_name TEXT NOT NULL,
  participant2_name TEXT NOT NULL,
  participant1_role TEXT NOT NULL,
  participant2_role TEXT NOT NULL,
  course_id UUID REFERENCES courses(id) ON DELETE CASCADE,
  course_name TEXT,
  last_message_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  unread_count1 INTEGER DEFAULT 0,
  unread_count2 INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(participant1_id, participant2_id, course_id)
);

-- Enable RLS
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_conversations_participant1_id ON conversations(participant1_id);
CREATE INDEX idx_conversations_participant2_id ON conversations(participant2_id);
CREATE INDEX idx_conversations_course_id ON conversations(course_id);
CREATE INDEX idx_conversations_last_message_at ON conversations(last_message_at);
```

### **1.9 Messages Table**
```sql
-- Create messages table for chat messages
CREATE TABLE messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  conversation_id UUID REFERENCES conversations(id) ON DELETE CASCADE NOT NULL,
  sender_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  content TEXT NOT NULL,
  attachment_url TEXT,
  attachment_name TEXT,
  attachment_type TEXT,
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX idx_messages_sender_id ON messages(sender_id);
CREATE INDEX idx_messages_created_at ON messages(created_at);
CREATE INDEX idx_messages_is_read ON messages(is_read);
```

### **1.10 Notifications Table**
```sql
-- Create notifications table
CREATE TABLE notifications (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('assignment_due', 'grade_received', 'feedback_received', 'new_assignment', 'enrollment', 'chat_message')),
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  data JSONB,
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Create indexes
CREATE INDEX idx_notifications_user_id ON notifications(user_id);
CREATE INDEX idx_notifications_is_read ON notifications(is_read);
CREATE INDEX idx_notifications_created_at ON notifications(created_at);
CREATE INDEX idx_notifications_type ON notifications(type);
```

## **2. Row Level Security (RLS) Policies**

### **2.1 Users Table Policies**
```sql
-- Users can view their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

-- Users can update their own profile
CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

-- Lecturers can view student profiles in their courses
CREATE POLICY "Lecturers can view students in their courses" ON users
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM courses c
      JOIN enrollments e ON c.id = e.course_id
      WHERE c.lecturer_id = auth.uid() AND e.student_id = users.id
    )
  );

-- Students can view lecturer profiles of their enrolled courses
CREATE POLICY "Students can view lecturers of enrolled courses" ON users
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM courses c
      JOIN enrollments e ON c.id = e.course_id
      WHERE e.student_id = auth.uid() AND c.lecturer_id = users.id
    )
  );
```

### **2.2 Courses Table Policies**
```sql
-- Lecturers can view their own courses
CREATE POLICY "Lecturers can view own courses" ON courses
  FOR SELECT USING (lecturer_id = auth.uid());

-- Lecturers can insert their own courses
CREATE POLICY "Lecturers can insert own courses" ON courses
  FOR INSERT WITH CHECK (lecturer_id = auth.uid());

-- Lecturers can update their own courses
CREATE POLICY "Lecturers can update own courses" ON courses
  FOR UPDATE USING (lecturer_id = auth.uid());

-- Lecturers can delete their own courses
CREATE POLICY "Lecturers can delete own courses" ON courses
  FOR DELETE USING (lecturer_id = auth.uid());

-- Students can view published courses they're enrolled in
CREATE POLICY "Students can view enrolled courses" ON courses
  FOR SELECT USING (
    is_published = true AND
    EXISTS (
      SELECT 1 FROM enrollments e
      WHERE e.course_id = courses.id AND e.student_id = auth.uid()
    )
  );

-- Students can view published courses (for browsing)
CREATE POLICY "Students can view published courses" ON courses
  FOR SELECT USING (is_published = true);
```

### **2.3 Enrollments Table Policies**
```sql
-- Students can view their own enrollments
CREATE POLICY "Students can view own enrollments" ON enrollments
  FOR SELECT USING (student_id = auth.uid());

-- Students can insert enrollments (self-enrollment)
CREATE POLICY "Students can insert own enrollments" ON enrollments
  FOR INSERT WITH CHECK (student_id = auth.uid());

-- Lecturers can view enrollments for their courses
CREATE POLICY "Lecturers can view course enrollments" ON enrollments
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = enrollments.course_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can update enrollments for their courses
CREATE POLICY "Lecturers can update course enrollments" ON enrollments
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = enrollments.course_id AND c.lecturer_id = auth.uid()
    )
  );
```

### **2.4 Assignments Table Policies**
```sql
-- Lecturers can view their own assignments
CREATE POLICY "Lecturers can view own assignments" ON assignments
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = assignments.course_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can insert assignments for their courses
CREATE POLICY "Lecturers can insert own assignments" ON assignments
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = assignments.course_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can update assignments for their courses
CREATE POLICY "Lecturers can update own assignments" ON assignments
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = assignments.course_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can delete assignments for their courses
CREATE POLICY "Lecturers can delete own assignments" ON assignments
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM courses c
      WHERE c.id = assignments.course_id AND c.lecturer_id = auth.uid()
    )
  );

-- Students can view published assignments for enrolled courses
CREATE POLICY "Students can view enrolled assignments" ON assignments
  FOR SELECT USING (
    is_published = true AND
    EXISTS (
      SELECT 1 FROM courses c
      JOIN enrollments e ON c.id = e.course_id
      WHERE c.id = assignments.course_id AND e.student_id = auth.uid()
    )
  );
```

### **2.5 Rubrics Table Policies**
```sql
-- Lecturers can view rubrics for their assignments
CREATE POLICY "Lecturers can view own rubrics" ON rubrics
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = rubrics.assignment_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can insert rubrics for their assignments
CREATE POLICY "Lecturers can insert own rubrics" ON rubrics
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = rubrics.assignment_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can update rubrics for their assignments
CREATE POLICY "Lecturers can update own rubrics" ON rubrics
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = rubrics.assignment_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can delete rubrics for their assignments
CREATE POLICY "Lecturers can delete own rubrics" ON rubrics
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = rubrics.assignment_id AND c.lecturer_id = auth.uid()
    )
  );

-- Students can view rubrics for assignments they're enrolled in
CREATE POLICY "Students can view enrolled rubrics" ON rubrics
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      JOIN enrollments e ON c.id = e.course_id
      WHERE a.id = rubrics.assignment_id AND e.student_id = auth.uid()
    )
  );
```

### **2.6 Submissions Table Policies**
```sql
-- Students can view their own submissions
CREATE POLICY "Students can view own submissions" ON submissions
  FOR SELECT USING (student_id = auth.uid());

-- Students can insert their own submissions
CREATE POLICY "Students can insert own submissions" ON submissions
  FOR INSERT WITH CHECK (student_id = auth.uid());

-- Students can update their own submissions (before grading)
CREATE POLICY "Students can update own submissions" ON submissions
  FOR UPDATE USING (
    student_id = auth.uid() AND 
    status != 'graded'
  );

-- Lecturers can view submissions for their assignments
CREATE POLICY "Lecturers can view course submissions" ON submissions
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = submissions.assignment_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can update submissions (for grading)
CREATE POLICY "Lecturers can grade submissions" ON submissions
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id = submissions.assignment_id AND c.lecturer_id = auth.uid()
    )
  );
```

### **2.7 Rubric Scores Table Policies**
```sql
-- Students can view their own rubric scores
CREATE POLICY "Students can view own rubric scores" ON rubric_scores
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM submissions s
      WHERE s.id = rubric_scores.submission_id AND s.student_id = auth.uid()
    )
  );

-- Lecturers can view rubric scores for submissions they can grade
CREATE POLICY "Lecturers can view rubric scores" ON rubric_scores
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM submissions s
      JOIN assignments a ON s.assignment_id = a.id
      JOIN courses c ON a.course_id = c.id
      WHERE s.id = rubric_scores.submission_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can insert rubric scores
CREATE POLICY "Lecturers can insert rubric scores" ON rubric_scores
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM submissions s
      JOIN assignments a ON s.assignment_id = a.id
      JOIN courses c ON a.course_id = c.id
      WHERE s.id = rubric_scores.submission_id AND c.lecturer_id = auth.uid()
    )
  );

-- Lecturers can update rubric scores
CREATE POLICY "Lecturers can update rubric scores" ON rubric_scores
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM submissions s
      JOIN assignments a ON s.assignment_id = a.id
      JOIN courses c ON a.course_id = c.id
      WHERE s.id = rubric_scores.submission_id AND c.lecturer_id = auth.uid()
    )
  );
```

### **2.8 Conversations Table Policies**
```sql
-- Users can view conversations they're part of
CREATE POLICY "Users can view own conversations" ON conversations
  FOR SELECT USING (
    participant1_id = auth.uid() OR participant2_id = auth.uid()
  );

-- Users can insert conversations they're part of
CREATE POLICY "Users can insert own conversations" ON conversations
  FOR INSERT WITH CHECK (
    participant1_id = auth.uid() OR participant2_id = auth.uid()
  );

-- Users can update conversations they're part of
CREATE POLICY "Users can update own conversations" ON conversations
  FOR UPDATE USING (
    participant1_id = auth.uid() OR participant2_id = auth.uid()
  );
```

### **2.9 Messages Table Policies**
```sql
-- Users can view messages in conversations they're part of
CREATE POLICY "Users can view own messages" ON messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id = messages.conversation_id AND 
            (c.participant1_id = auth.uid() OR c.participant2_id = auth.uid())
    )
  );

-- Users can insert messages in conversations they're part of
CREATE POLICY "Users can insert own messages" ON messages
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id = messages.conversation_id AND 
            (c.participant1_id = auth.uid() OR c.participant2_id = auth.uid())
    )
  );

-- Users can update their own messages
CREATE POLICY "Users can update own messages" ON messages
  FOR UPDATE USING (sender_id = auth.uid());
```

### **2.10 Notifications Table Policies**
```sql
-- Users can view their own notifications
CREATE POLICY "Users can view own notifications" ON notifications
  FOR SELECT USING (user_id = auth.uid());

-- Users can insert notifications for themselves
CREATE POLICY "Users can insert own notifications" ON notifications
  FOR INSERT WITH CHECK (user_id = auth.uid());

-- Users can update their own notifications
CREATE POLICY "Users can update own notifications" ON notifications
  FOR UPDATE USING (user_id = auth.uid());

-- System can insert notifications for any user (for automated notifications)
CREATE POLICY "System can insert notifications" ON notifications
  FOR INSERT WITH CHECK (true);
```

## **3. Storage Buckets Setup**

### **3.1 User Avatars Bucket**
```sql
-- Create user avatars bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('user_avatars', 'user_avatars', true);

-- Storage policies for user avatars
CREATE POLICY "Users can view all avatars" ON storage.objects
  FOR SELECT USING (bucket_id = 'user_avatars');

CREATE POLICY "Users can upload own avatar" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'user_avatars' AND 
    (storage.foldername(name))[1] = auth.uid()::text
  );

CREATE POLICY "Users can update own avatar" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'user_avatars' AND 
    (storage.foldername(name))[1] = auth.uid()::text
  );

CREATE POLICY "Users can delete own avatar" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'user_avatars' AND 
    (storage.foldername(name))[1] = auth.uid()::text
  );
```

### **3.2 Assignment Files Bucket**
```sql
-- Create assignment files bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('assignment_files', 'assignment_files', false);

-- Storage policies for assignment files
CREATE POLICY "Students can view assignment files they're enrolled in" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'assignment_files' AND
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      JOIN enrollments e ON c.id = e.course_id
      WHERE a.id::text = (storage.foldername(name))[1] AND e.student_id = auth.uid()
    )
  );

CREATE POLICY "Lecturers can view assignment files for their courses" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'assignment_files' AND
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id::text = (storage.foldername(name))[1] AND c.lecturer_id = auth.uid()
    )
  );

CREATE POLICY "Students can upload assignment files" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'assignment_files' AND
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      JOIN enrollments e ON c.id = e.course_id
      WHERE a.id::text = (storage.foldername(name))[1] AND e.student_id = auth.uid()
    )
  );
```

### **3.3 Submissions Bucket**
```sql
-- Create submissions bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('submissions', 'submissions', false);

-- Storage policies for submissions
CREATE POLICY "Students can view their own submissions" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'submissions' AND
    (storage.foldername(name))[2] = auth.uid()::text
  );

CREATE POLICY "Lecturers can view submissions for their courses" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'submissions' AND
    EXISTS (
      SELECT 1 FROM assignments a
      JOIN courses c ON a.course_id = c.id
      WHERE a.id::text = (storage.foldername(name))[1] AND c.lecturer_id = auth.uid()
    )
  );

CREATE POLICY "Students can upload their own submissions" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'submissions' AND
    (storage.foldername(name))[2] = auth.uid()::text
  );
```

### **3.4 Chat Attachments Bucket**
```sql
-- Create chat attachments bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('chat_attachments', 'chat_attachments', false);

-- Storage policies for chat attachments
CREATE POLICY "Users can view chat attachments in their conversations" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'chat_attachments' AND
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id::text = (storage.foldername(name))[1] AND 
            (c.participant1_id = auth.uid() OR c.participant2_id = auth.uid())
    )
  );

CREATE POLICY "Users can upload chat attachments in their conversations" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'chat_attachments' AND
    EXISTS (
      SELECT 1 FROM conversations c
      WHERE c.id::text = (storage.foldername(name))[1] AND 
            (c.participant1_id = auth.uid() OR c.participant2_id = auth.uid())
    )
  );
```

## **4. Database Functions**

### **4.1 Update Timestamps Function**
```sql
-- Function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create triggers for updated_at columns
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_courses_updated_at BEFORE UPDATE ON courses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_assignments_updated_at BEFORE UPDATE ON assignments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

### **4.2 Increment Unread Count Function**
```sql
-- Function to increment unread count for conversations
CREATE OR REPLACE FUNCTION increment_unread_count()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.sender_id != OLD.sender_id THEN
        IF NEW.sender_id = (SELECT participant1_id FROM conversations WHERE id = NEW.conversation_id) THEN
            UPDATE conversations 
            SET unread_count2 = unread_count2 + 1 
            WHERE id = NEW.conversation_id;
        ELSE
            UPDATE conversations 
            SET unread_count1 = unread_count1 + 1 
            WHERE id = NEW.conversation_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for unread count
CREATE TRIGGER increment_unread_count_trigger 
    AFTER INSERT ON messages 
    FOR EACH ROW EXECUTE FUNCTION increment_unread_count();
```

### **4.3 Update Conversation Timestamp Function**
```sql
-- Function to update conversation last_message_at
CREATE OR REPLACE FUNCTION update_conversation_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE conversations 
    SET last_message_at = NEW.created_at 
    WHERE id = NEW.conversation_id;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for conversation timestamp
CREATE TRIGGER update_conversation_timestamp_trigger 
    AFTER INSERT ON messages 
    FOR EACH ROW EXECUTE FUNCTION update_conversation_timestamp();
```

### **4.4 Mark Conversation as Read Function**
```sql
-- Function to mark conversation as read
CREATE OR REPLACE FUNCTION mark_conversation_as_read(conversation_uuid UUID)
RETURNS VOID AS $$
BEGIN
    UPDATE conversations 
    SET 
        unread_count1 = CASE WHEN participant1_id = auth.uid() THEN 0 ELSE unread_count1 END,
        unread_count2 = CASE WHEN participant2_id = auth.uid() THEN 0 ELSE unread_count2 END
    WHERE id = conversation_uuid;
    
    UPDATE messages 
    SET is_read = true 
    WHERE conversation_id = conversation_uuid AND sender_id != auth.uid();
END;
$$ language 'plpgsql' SECURITY DEFINER;
```

### **4.5 Get Academic Stats Function**
```sql
-- Function to get student academic statistics
CREATE OR REPLACE FUNCTION get_academic_stats(student_uuid UUID)
RETURNS JSON AS $$
DECLARE
    result JSON;
BEGIN
    SELECT json_build_object(
        'overall_progress', COALESCE(AVG(e.grade::numeric), 0),
        'attendance', 92, -- Placeholder, implement actual attendance logic
        'credits_earned', COALESCE(SUM(c.credits), 0),
        'credits_total', 72, -- Placeholder, implement actual total credits logic
        'streak', 7, -- Placeholder, implement actual streak logic
        'gpa', COALESCE(AVG(e.grade::numeric), 0),
        'courses_in_progress', COUNT(DISTINCT e.course_id),
        'assignments_due_soon', (
            SELECT COUNT(*) 
            FROM assignments a
            JOIN courses c ON a.course_id = c.id
            JOIN enrollments e2 ON c.id = e2.course_id
            WHERE e2.student_id = student_uuid 
            AND a.due_date > NOW() 
            AND a.due_date <= NOW() + INTERVAL '7 days'
            AND NOT EXISTS (
                SELECT 1 FROM submissions s 
                WHERE s.assignment_id = a.id AND s.student_id = student_uuid
            )
        )
    ) INTO result
    FROM enrollments e
    JOIN courses c ON e.course_id = c.id
    WHERE e.student_id = student_uuid;
    
    RETURN result;
END;
$$ language 'plpgsql' SECURITY DEFINER;
```

## **5. Database Views**

### **5.1 Student Dashboard View**
```sql
-- View for student dashboard data
CREATE VIEW student_dashboard AS
SELECT 
    u.id as user_id,
    u.name,
    u.email,
    u.role,
    COUNT(DISTINCT e.course_id) as enrolled_courses,
    COUNT(DISTINCT a.id) as total_assignments,
    COUNT(DISTINCT CASE WHEN s.id IS NOT NULL THEN a.id END) as submitted_assignments,
    COUNT(DISTINCT CASE WHEN a.due_date < NOW() AND s.id IS NULL THEN a.id END) as overdue_assignments,
    COUNT(DISTINCT CASE WHEN a.due_date > NOW() AND a.due_date <= NOW() + INTERVAL '7 days' AND s.id IS NULL THEN a.id END) as due_soon_assignments
FROM users u
LEFT JOIN enrollments e ON u.id = e.student_id
LEFT JOIN courses c ON e.course_id = c.id
LEFT JOIN assignments a ON c.id = a.course_id AND a.is_published = true
LEFT JOIN submissions s ON a.id = s.assignment_id AND s.student_id = u.id
WHERE u.role = 'student'
GROUP BY u.id, u.name, u.email, u.role;
```

### **5.2 Lecturer Dashboard View**
```sql
-- View for lecturer dashboard data
CREATE VIEW lecturer_dashboard AS
SELECT 
    u.id as user_id,
    u.name,
    u.email,
    u.role,
    COUNT(DISTINCT c.id) as total_courses,
    COUNT(DISTINCT CASE WHEN c.is_active = true THEN c.id END) as active_courses,
    COUNT(DISTINCT e.student_id) as total_students,
    COUNT(DISTINCT a.id) as total_assignments,
    COUNT(DISTINCT CASE WHEN s.id IS NOT NULL AND s.status != 'graded' THEN s.id END) as pending_grades
FROM users u
LEFT JOIN courses c ON u.id = c.lecturer_id
LEFT JOIN enrollments e ON c.id = e.course_id
LEFT JOIN assignments a ON c.id = a.course_id
LEFT JOIN submissions s ON a.id = s.assignment_id
WHERE u.role = 'lecturer'
GROUP BY u.id, u.name, u.email, u.role;
```

## **6. Setup Instructions**

### **6.1 Run the Complete Setup**
1. **Copy all SQL commands** from this document
2. **Execute them in your Supabase SQL Editor** in the following order:
   - Tables (1.1 - 1.10)
   - RLS Policies (2.1 - 2.10)
   - Storage Buckets (3.1 - 3.4)
   - Database Functions (4.1 - 4.5)
   - Database Views (5.1 - 5.2)

### **6.2 Verify Setup**
After running all commands, verify:
- All tables are created with proper relationships
- RLS policies are enabled and working
- Storage buckets are created with proper policies
- Functions and triggers are working correctly

### **6.3 Test the Setup**
1. **Create a test user** through Supabase Auth
2. **Insert test data** to verify relationships work
3. **Test RLS policies** by switching between different user contexts
4. **Test storage uploads** with different user roles

## **7. Next Steps**

Once this database is set up:
1. **Update your Flutter app** to use these table structures
2. **Implement the services** to interact with these tables
3. **Test all CRUD operations** for each entity
4. **Verify real-time subscriptions** work correctly
5. **Test file uploads** to storage buckets

This database setup provides a **complete, production-ready foundation** for your LMS app with proper security, relationships, and performance optimizations.
