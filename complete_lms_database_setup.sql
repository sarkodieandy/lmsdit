-- Complete LMS Database Setup for Supabase
-- This script creates the entire database structure for your LMS application
-- Run this in your Supabase SQL Editor to set up everything from scratch

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- 1. USERS TABLE (Authentication and User Management)
-- =====================================================

CREATE TABLE IF NOT EXISTS users (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('student', 'lecturer', 'admin')),
    profile_picture_url TEXT,
    phone_number TEXT,
    date_of_birth DATE,
    address TEXT,
    bio TEXT,
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 2. COURSES TABLE (Course Management)
-- =====================================================

CREATE TABLE IF NOT EXISTS courses (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    code TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    credits INTEGER DEFAULT 3,
    lecturer_id UUID NOT NULL,
    max_students INTEGER DEFAULT 50,
    is_active BOOLEAN DEFAULT true,
    start_date DATE,
    end_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (lecturer_id) REFERENCES users(id) ON DELETE CASCADE
);

-- =====================================================
-- 3. ENROLLMENTS TABLE (Student Course Registration)
-- =====================================================

CREATE TABLE IF NOT EXISTS enrollments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    student_id UUID NOT NULL,
    course_id UUID NOT NULL,
    enrollment_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'dropped', 'completed', 'suspended')),
    grade TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE,
    UNIQUE(student_id, course_id)
);

-- =====================================================
-- 4. ASSIGNMENTS TABLE (Assignment Management)
-- =====================================================

CREATE TABLE IF NOT EXISTS assignments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    course_id UUID NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    instructions TEXT,
    due_date TIMESTAMP WITH TIME ZONE NOT NULL,
    max_score INTEGER DEFAULT 100,
    file_requirements TEXT[],
    allowed_file_types TEXT[] DEFAULT ARRAY['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'],
    max_file_size BIGINT DEFAULT 10485760,
    is_published BOOLEAN DEFAULT false,
    is_archived BOOLEAN DEFAULT false,
    has_submissions BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
);

-- =====================================================
-- 5. SUBMISSIONS TABLE (Assignment Submissions)
-- =====================================================

CREATE TABLE IF NOT EXISTS submissions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    assignment_id UUID NOT NULL,
    student_id UUID NOT NULL,
    file_url TEXT NOT NULL,
    file_name TEXT NOT NULL,
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status TEXT DEFAULT 'submitted' CHECK (status IN ('submitted', 'late', 'graded', 'returned')),
    grade DECIMAL(5,2),
    feedback TEXT,
    graded_at TIMESTAMP WITH TIME ZONE,
    graded_by UUID,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (assignment_id) REFERENCES assignments(id) ON DELETE CASCADE,
    FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (graded_by) REFERENCES users(id) ON DELETE SET NULL
);

-- =====================================================
-- 6. GRADES TABLE (Grade Management)
-- =====================================================

CREATE TABLE IF NOT EXISTS grades (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    student_id UUID NOT NULL,
    course_id UUID NOT NULL,
    assignment_id UUID,
    grade DECIMAL(5,2) NOT NULL,
    max_score INTEGER DEFAULT 100,
    percentage DECIMAL(5,2),
    letter_grade TEXT,
    comments TEXT,
    graded_by UUID NOT NULL,
    graded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE,
    FOREIGN KEY (assignment_id) REFERENCES assignments(id) ON DELETE SET NULL,
    FOREIGN KEY (graded_by) REFERENCES users(id) ON DELETE CASCADE
);

-- =====================================================
-- 7. NOTIFICATIONS TABLE (System Notifications)
-- =====================================================

CREATE TABLE IF NOT EXISTS notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT DEFAULT 'info' CHECK (type IN ('info', 'success', 'warning', 'error')),
    is_read BOOLEAN DEFAULT false,
    related_entity_type TEXT,
    related_entity_id UUID,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- =====================================================
-- 8. CHAT CONVERSATIONS TABLE (Messaging System)
-- =====================================================

CREATE TABLE IF NOT EXISTS chat_conversations (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title TEXT,
    conversation_type TEXT DEFAULT 'direct' CHECK (conversation_type IN ('direct', 'group', 'course')),
    course_id UUID,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE SET NULL
);

-- =====================================================
-- 9. CHAT PARTICIPANTS TABLE (Conversation Members)
-- =====================================================

CREATE TABLE IF NOT EXISTS chat_participants (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    conversation_id UUID NOT NULL,
    user_id UUID NOT NULL,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_active BOOLEAN DEFAULT true,
    FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE(conversation_id, user_id)
);

-- =====================================================
-- 10. MESSAGES TABLE (Chat Messages)
-- =====================================================

CREATE TABLE IF NOT EXISTS messages (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    conversation_id UUID NOT NULL,
    sender_id UUID NOT NULL,
    content TEXT NOT NULL,
    message_type TEXT DEFAULT 'text' CHECK (message_type IN ('text', 'file', 'image')),
    file_url TEXT,
    file_name TEXT,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id) ON DELETE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE
);

-- =====================================================
-- 11. LECTURES TABLE (Course Content)
-- =====================================================

CREATE TABLE IF NOT EXISTS lectures (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    course_id UUID NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    content TEXT,
    video_url TEXT,
    document_url TEXT,
    order_index INTEGER DEFAULT 0,
    is_published BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
);

-- =====================================================
-- 12. RUBRICS TABLE (Grading Criteria)
-- =====================================================

CREATE TABLE IF NOT EXISTS rubrics (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    assignment_id UUID NOT NULL,
    criteria JSONB NOT NULL,
    total_points INTEGER DEFAULT 100,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    FOREIGN KEY (assignment_id) REFERENCES assignments(id) ON DELETE CASCADE
);

-- =====================================================
-- CREATE INDEXES FOR PERFORMANCE
-- =====================================================

-- Users table indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);
CREATE INDEX IF NOT EXISTS idx_users_is_active ON users(is_active);

-- Courses table indexes
CREATE INDEX IF NOT EXISTS idx_courses_lecturer_id ON courses(lecturer_id);
CREATE INDEX IF NOT EXISTS idx_courses_code ON courses(code);
CREATE INDEX IF NOT EXISTS idx_courses_is_active ON courses(is_active);

-- Enrollments table indexes
CREATE INDEX IF NOT EXISTS idx_enrollments_student_id ON enrollments(student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_course_id ON enrollments(course_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_status ON enrollments(status);

-- Assignments table indexes
CREATE INDEX IF NOT EXISTS idx_assignments_course_id ON assignments(course_id);
CREATE INDEX IF NOT EXISTS idx_assignments_is_published ON assignments(is_published);
CREATE INDEX IF NOT EXISTS idx_assignments_due_date ON assignments(due_date);

-- Submissions table indexes
CREATE INDEX IF NOT EXISTS idx_submissions_assignment_id ON submissions(assignment_id);
CREATE INDEX IF NOT EXISTS idx_submissions_student_id ON submissions(student_id);
CREATE INDEX IF NOT EXISTS idx_submissions_status ON submissions(status);
CREATE INDEX IF NOT EXISTS idx_submissions_submitted_at ON submissions(submitted_at);

-- Grades table indexes
CREATE INDEX IF NOT EXISTS idx_grades_student_id ON grades(student_id);
CREATE INDEX IF NOT EXISTS idx_grades_course_id ON grades(course_id);
CREATE INDEX IF NOT EXISTS idx_grades_assignment_id ON grades(assignment_id);

-- Notifications table indexes
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON notifications(created_at);

-- Chat indexes
CREATE INDEX IF NOT EXISTS idx_chat_participants_conversation_id ON chat_participants(conversation_id);
CREATE INDEX IF NOT EXISTS idx_chat_participants_user_id ON chat_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at);

-- Lectures indexes
CREATE INDEX IF NOT EXISTS idx_lectures_course_id ON lectures(course_id);
CREATE INDEX IF NOT EXISTS idx_lectures_order_index ON lectures(order_index);
CREATE INDEX IF NOT EXISTS idx_lectures_is_published ON lectures(is_published);

-- =====================================================
-- ENABLE ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE grades ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE lectures ENABLE ROW LEVEL SECURITY;
ALTER TABLE rubrics ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- CREATE RLS POLICIES
-- =====================================================

-- Users policies
CREATE POLICY "Users can view own profile" ON users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON users
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Courses policies
CREATE POLICY "Anyone can view published courses" ON courses
    FOR SELECT USING (is_active = true);

CREATE POLICY "Lecturers can view own courses" ON courses
    FOR SELECT USING (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can manage own courses" ON courses
    FOR ALL USING (lecturer_id = auth.uid());

-- Enrollments policies
CREATE POLICY "Students can view own enrollments" ON enrollments
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can view course enrollments" ON enrollments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM courses c 
            WHERE c.id = enrollments.course_id 
            AND c.lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Students can enroll in courses" ON enrollments
    FOR INSERT WITH CHECK (student_id = auth.uid());

-- Assignments policies
CREATE POLICY "Anyone can view published assignments" ON assignments
    FOR SELECT USING (is_published = true);

CREATE POLICY "Lecturers can manage own assignments" ON assignments
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM courses c 
            WHERE c.id = assignments.course_id 
            AND c.lecturer_id = auth.uid()
        )
    );

-- Submissions policies
CREATE POLICY "Students can view own submissions" ON submissions
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Students can insert own submissions" ON submissions
    FOR INSERT WITH CHECK (student_id = auth.uid());

CREATE POLICY "Students can update own submissions" ON submissions
    FOR UPDATE USING (student_id = auth.uid() AND status = 'submitted');

CREATE POLICY "Lecturers can view submissions for their assignments" ON submissions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM assignments a 
            JOIN courses c ON a.course_id = c.id
            WHERE a.id = submissions.assignment_id 
            AND c.lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Lecturers can grade submissions" ON submissions
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM assignments a 
            JOIN courses c ON a.course_id = c.id
            WHERE a.id = submissions.assignment_id 
            AND c.lecturer_id = auth.uid()
        )
    );

-- Grades policies
CREATE POLICY "Students can view own grades" ON grades
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can manage grades for their courses" ON grades
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM courses c 
            WHERE c.id = grades.course_id 
            AND c.lecturer_id = auth.uid()
        )
    );

-- Notifications policies
CREATE POLICY "Users can view own notifications" ON notifications
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update own notifications" ON notifications
    FOR UPDATE USING (user_id = auth.uid());

-- Chat policies
CREATE POLICY "Users can view conversations they participate in" ON chat_conversations
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_participants cp 
            WHERE cp.conversation_id = chat_conversations.id 
            AND cp.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can view participants in their conversations" ON chat_participants
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_participants cp 
            WHERE cp.conversation_id = chat_participants.conversation_id 
            AND cp.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can view messages in their conversations" ON messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_participants cp 
            WHERE cp.conversation_id = messages.conversation_id 
            AND cp.user_id = auth.uid()
        )
    );

CREATE POLICY "Users can send messages to their conversations" ON messages
    FOR INSERT WITH CHECK (sender_id = auth.uid());

-- Lectures policies
CREATE POLICY "Anyone can view published lectures" ON lectures
    FOR SELECT USING (is_published = true);

CREATE POLICY "Lecturers can manage lectures for their courses" ON lectures
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM courses c 
            WHERE c.id = lectures.course_id 
            AND c.lecturer_id = auth.uid()
        )
    );

-- Rubrics policies
CREATE POLICY "Lecturers can manage rubrics for their assignments" ON rubrics
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM assignments a 
            JOIN courses c ON a.course_id = c.id
            WHERE a.id = rubrics.assignment_id 
            AND c.lecturer_id = auth.uid()
        )
    );

-- =====================================================
-- CREATE UTILITY FUNCTIONS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers for updated_at columns
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_courses_updated_at
    BEFORE UPDATE ON courses
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_assignments_updated_at
    BEFORE UPDATE ON assignments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_submissions_updated_at
    BEFORE UPDATE ON submissions
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_grades_updated_at
    BEFORE UPDATE ON grades
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_chat_conversations_updated_at
    BEFORE UPDATE ON chat_conversations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_lectures_updated_at
    BEFORE UPDATE ON lectures
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_rubrics_updated_at
    BEFORE UPDATE ON rubrics
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Function to calculate letter grade
CREATE OR REPLACE FUNCTION calculate_letter_grade(score DECIMAL, max_score INTEGER)
RETURNS TEXT AS $$
BEGIN
    IF score IS NULL OR max_score IS NULL THEN
        RETURN NULL;
    END IF;
    
    DECLARE
        percentage DECIMAL;
    BEGIN
        percentage := (score / max_score) * 100;
        
        IF percentage >= 90 THEN
            RETURN 'A';
        ELSIF percentage >= 80 THEN
            RETURN 'B';
        ELSIF percentage >= 70 THEN
            RETURN 'C';
        ELSIF percentage >= 60 THEN
            RETURN 'D';
        ELSE
            RETURN 'F';
        END IF;
    END;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- INSERT SAMPLE DATA (OPTIONAL)
-- =====================================================

-- Insert sample admin user
INSERT INTO users (id, email, full_name, role, is_active, email_verified)
VALUES (
    '550e8400-e29b-41d4-a716-446655440000',
    'admin@lms.com',
    'System Administrator',
    'admin',
    true,
    true
) ON CONFLICT (id) DO NOTHING;

-- Insert sample lecturer
INSERT INTO users (id, email, full_name, role, is_active, email_verified)
VALUES (
    '550e8400-e29b-41d4-a716-446655440001',
    'lecturer@lms.com',
    'John Lecturer',
    'lecturer',
    true,
    true
) ON CONFLICT (id) DO NOTHING;

-- Insert sample student
INSERT INTO users (id, email, full_name, role, is_active, email_verified)
VALUES (
    '550e8400-e29b-41d4-a716-446655440002',
    'student@lms.com',
    'Jane Student',
    'student',
    true,
    true
) ON CONFLICT (id) DO NOTHING;

-- Insert sample course
INSERT INTO courses (id, code, title, description, lecturer_id, is_active)
VALUES (
    '550e8400-e29b-41d4-a716-446655440003',
    'CS101',
    'Introduction to Computer Science',
    'Basic concepts of computer science and programming',
    '550e8400-e29b-41d4-a716-446655440001',
    true
) ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- FINAL VALIDATION AND SUMMARY
-- =====================================================

-- Show all created tables
SELECT 
    'DATABASE SETUP COMPLETED SUCCESSFULLY' as status,
    COUNT(*) as total_tables
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_type = 'BASE TABLE';

-- Show table structure summary
SELECT 
    table_name,
    COUNT(*) as column_count
FROM information_schema.columns 
WHERE table_schema = 'public'
GROUP BY table_name
ORDER BY table_name;

-- Show foreign key relationships
SELECT 
    tc.table_name, 
    kcu.column_name, 
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name,
    tc.constraint_name
FROM 
    information_schema.table_constraints AS tc 
    JOIN information_schema.key_column_usage AS kcu
      ON tc.constraint_name = kcu.constraint_name
    JOIN information_schema.constraint_column_usage AS ccu
      ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY' 
    AND tc.table_schema = 'public'
ORDER BY tc.table_name, kcu.column_name;

-- Final success message
SELECT '🎉 Complete LMS Database Setup Completed Successfully!' as message;
SELECT 'Your database is now ready for the full LMS application!' as details;
SELECT 'All tables, relationships, security policies, and indexes have been created.' as summary;
