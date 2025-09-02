-- Complete LMS Database Setup with Safety Checks
-- This script safely creates a secure database structure for the LMS application
-- It handles existing types and tables gracefully

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Create custom types (only if they don't exist)
DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('student', 'lecturer', 'admin');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE enrollment_status AS ENUM ('active', 'inactive', 'pending', 'completed');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE assignment_status AS ENUM ('draft', 'published', 'submitted', 'graded', 'overdue');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE submission_status AS ENUM ('pending', 'submitted', 'late', 'graded', 'returned');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Users table (extends Supabase auth.users)
CREATE TABLE IF NOT EXISTS public.users (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    profile_picture_url TEXT,
    role user_role NOT NULL DEFAULT 'student',
    department TEXT,
    bio TEXT,
    phone TEXT,
    date_of_birth DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_login TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT true,
    email_verified BOOLEAN DEFAULT false
);

-- Courses table
CREATE TABLE IF NOT EXISTS public.courses (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title TEXT NOT NULL,
    code TEXT UNIQUE NOT NULL,
    description TEXT,
    credits INTEGER DEFAULT 3,
    lecturer_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    max_students INTEGER DEFAULT 50,
    start_date DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    syllabus_url TEXT,
    course_image_url TEXT
);

-- Enrollments table
CREATE TABLE IF NOT EXISTS public.enrollments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    student_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE NOT NULL,
    status enrollment_status DEFAULT 'pending',
    enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    grade TEXT,
    gpa DECIMAL(3,2),
    UNIQUE(student_id, course_id)
);

-- Assignments table
CREATE TABLE IF NOT EXISTS public.assignments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE NOT NULL,
    lecturer_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    due_date TIMESTAMP WITH TIME ZONE NOT NULL,
    max_score INTEGER DEFAULT 100,
    weight DECIMAL(5,2) DEFAULT 100.00,
    status assignment_status DEFAULT 'draft',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    instructions TEXT,
    rubric_url TEXT,
    attachment_urls TEXT[]
);

-- Assignment submissions table
CREATE TABLE IF NOT EXISTS public.submissions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    assignment_id UUID REFERENCES public.assignments(id) ON DELETE CASCADE NOT NULL,
    student_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status submission_status DEFAULT 'pending',
    score DECIMAL(5,2),
    feedback TEXT,
    graded_by UUID REFERENCES public.users(id),
    graded_at TIMESTAMP WITH TIME ZONE,
    attachment_urls TEXT[],
    submission_text TEXT,
    late_submission BOOLEAN DEFAULT false,
    UNIQUE(assignment_id, student_id)
);

-- Grades table
CREATE TABLE IF NOT EXISTS public.grades (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    student_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE NOT NULL,
    assignment_id UUID REFERENCES public.assignments(id) ON DELETE CASCADE,
    score DECIMAL(5,2) NOT NULL,
    max_score DECIMAL(5,2) NOT NULL,
    percentage DECIMAL(5,2),
    letter_grade TEXT,
    feedback TEXT,
    graded_by UUID REFERENCES public.users(id) NOT NULL,
    graded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Chat conversations table
CREATE TABLE IF NOT EXISTS public.chat_conversations (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    title TEXT NOT NULL,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE,
    created_by UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_group_chat BOOLEAN DEFAULT false,
    is_archived BOOLEAN DEFAULT false
);

-- Chat participants table
CREATE TABLE IF NOT EXISTS public.chat_participants (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    conversation_id UUID REFERENCES public.chat_conversations(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_admin BOOLEAN DEFAULT false,
    last_read_at TIMESTAMP WITH TIME ZONE,
    UNIQUE(conversation_id, user_id)
);

-- Chat messages table
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    conversation_id UUID REFERENCES public.chat_conversations(id) ON DELETE CASCADE NOT NULL,
    sender_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    message_type TEXT DEFAULT 'text',
    attachment_url TEXT,
    sent_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    edited_at TIMESTAMP WITH TIME ZONE,
    is_deleted BOOLEAN DEFAULT false,
    reply_to_id UUID REFERENCES public.chat_messages(id)
);

-- Notifications table
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL,
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    read_at TIMESTAMP WITH TIME ZONE,
    action_url TEXT,
    metadata JSONB
);

-- Course materials table
CREATE TABLE IF NOT EXISTS public.course_materials (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    file_url TEXT,
    file_type TEXT,
    file_size BIGINT,
    uploaded_by UUID REFERENCES public.users(id) NOT NULL,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    is_public BOOLEAN DEFAULT true,
    download_count INTEGER DEFAULT 0
);

-- Attendance table
CREATE TABLE IF NOT EXISTS public.attendance (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    student_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    course_id UUID REFERENCES public.courses(id) ON DELETE CASCADE NOT NULL,
    date DATE NOT NULL,
    status TEXT DEFAULT 'present',
    marked_by UUID REFERENCES public.users(id),
    marked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    notes TEXT,
    UNIQUE(student_id, course_id, date)
);

-- Create indexes for better performance (only if they don't exist)
DO $$ BEGIN
    CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
    CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);
    CREATE INDEX IF NOT EXISTS idx_courses_lecturer_id ON public.courses(lecturer_id);
    CREATE INDEX IF NOT EXISTS idx_courses_code ON public.courses(code);
    CREATE INDEX IF NOT EXISTS idx_enrollments_student_id ON public.enrollments(student_id);
    CREATE INDEX IF NOT EXISTS idx_enrollments_course_id ON public.enrollments(course_id);
    CREATE INDEX IF NOT EXISTS idx_assignments_course_id ON public.assignments(course_id);
    CREATE INDEX IF NOT EXISTS idx_assignments_lecturer_id ON public.assignments(lecturer_id);
    CREATE INDEX IF NOT EXISTS idx_submissions_assignment_id ON public.submissions(assignment_id);
    CREATE INDEX IF NOT EXISTS idx_submissions_student_id ON public.submissions(student_id);
    CREATE INDEX IF NOT EXISTS idx_grades_student_id ON public.grades(student_id);
    CREATE INDEX IF NOT EXISTS idx_grades_course_id ON public.grades(course_id);
    CREATE INDEX IF NOT EXISTS idx_chat_messages_conversation_id ON public.chat_messages(conversation_id);
    CREATE INDEX IF NOT EXISTS idx_chat_messages_sender_id ON public.chat_messages(sender_id);
    CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply updated_at triggers (drop and recreate to avoid conflicts)
DROP TRIGGER IF EXISTS update_users_updated_at ON public.users;
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_courses_updated_at ON public.courses;
CREATE TRIGGER update_courses_updated_at BEFORE UPDATE ON public.courses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_assignments_updated_at ON public.assignments;
CREATE TRIGGER update_assignments_updated_at BEFORE UPDATE ON public.assignments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_grades_updated_at ON public.grades;
CREATE TRIGGER update_grades_updated_at BEFORE UPDATE ON public.grades
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_chat_conversations_updated_at ON public.chat_conversations;
CREATE TRIGGER update_chat_conversations_updated_at BEFORE UPDATE ON public.chat_conversations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Enable Row Level Security (RLS)
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.grades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.course_materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;

-- Drop existing policies to avoid conflicts
DROP POLICY IF EXISTS "Users can view their own profile" ON public.users;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.users;
DROP POLICY IF EXISTS "Lecturers can view student profiles in their courses" ON public.users;

DROP POLICY IF EXISTS "Anyone can view active courses" ON public.courses;
DROP POLICY IF EXISTS "Lecturers can create courses" ON public.courses;
DROP POLICY IF EXISTS "Lecturers can update their own courses" ON public.courses;
DROP POLICY IF EXISTS "Lecturers can delete their own courses" ON public.courses;

DROP POLICY IF EXISTS "Students can view their own enrollments" ON public.enrollments;
DROP POLICY IF EXISTS "Lecturers can view enrollments in their courses" ON public.enrollments;
DROP POLICY IF EXISTS "Students can enroll in courses" ON public.enrollments;
DROP POLICY IF EXISTS "Lecturers can manage enrollments in their courses" ON public.enrollments;

DROP POLICY IF EXISTS "Students can view assignments in enrolled courses" ON public.assignments;
DROP POLICY IF EXISTS "Lecturers can view assignments in their courses" ON public.assignments;
DROP POLICY IF EXISTS "Lecturers can create assignments in their courses" ON public.assignments;
DROP POLICY IF EXISTS "Lecturers can update their own assignments" ON public.assignments;
DROP POLICY IF EXISTS "Lecturers can delete their own assignments" ON public.assignments;

DROP POLICY IF EXISTS "Students can view their own submissions" ON public.submissions;
DROP POLICY IF EXISTS "Lecturers can view submissions in their courses" ON public.submissions;
DROP POLICY IF EXISTS "Students can create submissions" ON public.submissions;
DROP POLICY IF EXISTS "Lecturers can update submissions in their courses" ON public.submissions;

DROP POLICY IF EXISTS "Students can view their own grades" ON public.grades;
DROP POLICY IF EXISTS "Lecturers can view grades in their courses" ON public.grades;
DROP POLICY IF EXISTS "Lecturers can create grades in their courses" ON public.grades;
DROP POLICY IF EXISTS "Lecturers can update grades in their courses" ON public.grades;

DROP POLICY IF EXISTS "Users can view conversations they participate in" ON public.chat_conversations;
DROP POLICY IF EXISTS "Users can create conversations" ON public.chat_conversations;
DROP POLICY IF EXISTS "Users can view messages in their conversations" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can send messages in their conversations" ON public.chat_messages;
DROP POLICY IF EXISTS "Users can update their own messages" ON public.chat_messages;

DROP POLICY IF EXISTS "Users can view their own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications;

DROP POLICY IF EXISTS "Anyone can view public course materials" ON public.course_materials;
DROP POLICY IF EXISTS "Lecturers can manage materials in their courses" ON public.course_materials;

DROP POLICY IF EXISTS "Students can view their own attendance" ON public.attendance;
DROP POLICY IF EXISTS "Lecturers can manage attendance in their courses" ON public.attendance;

-- RLS Policies for Users table
CREATE POLICY "Users can view their own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Lecturers can view student profiles in their courses" ON public.users
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.courses c
            WHERE c.lecturer_id = auth.uid()
            AND EXISTS (
                SELECT 1 FROM public.enrollments e
                WHERE e.course_id = c.id AND e.student_id = users.id
            )
        )
    );

-- RLS Policies for Courses table
CREATE POLICY "Anyone can view active courses" ON public.courses
    FOR SELECT USING (is_active = true);

CREATE POLICY "Lecturers can create courses" ON public.courses
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND role IN ('lecturer', 'admin')
        )
    );

CREATE POLICY "Lecturers can update their own courses" ON public.courses
    FOR UPDATE USING (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can delete their own courses" ON public.courses
    FOR DELETE USING (lecturer_id = auth.uid());

-- RLS Policies for Enrollments table
CREATE POLICY "Students can view their own enrollments" ON public.enrollments
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can view enrollments in their courses" ON public.enrollments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Students can enroll in courses" ON public.enrollments
    FOR INSERT WITH CHECK (student_id = auth.uid());

CREATE POLICY "Lecturers can manage enrollments in their courses" ON public.enrollments
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- RLS Policies for Assignments table
CREATE POLICY "Students can view assignments in enrolled courses" ON public.assignments
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.enrollments
            WHERE course_id = course_id AND student_id = auth.uid()
        )
    );

CREATE POLICY "Lecturers can view assignments in their courses" ON public.assignments
    FOR SELECT USING (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can create assignments in their courses" ON public.assignments
    FOR INSERT WITH CHECK (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can update their own assignments" ON public.assignments
    FOR UPDATE USING (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can delete their own assignments" ON public.assignments
    FOR DELETE USING (lecturer_id = auth.uid());

-- RLS Policies for Submissions table
CREATE POLICY "Students can view their own submissions" ON public.submissions
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can view submissions in their courses" ON public.submissions
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.assignments a
            JOIN public.courses c ON a.course_id = c.id
            WHERE a.id = assignment_id AND c.lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Students can create submissions" ON public.submissions
    FOR INSERT WITH CHECK (student_id = auth.uid());

CREATE POLICY "Lecturers can update submissions in their courses" ON public.submissions
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.assignments a
            JOIN public.courses c ON a.course_id = c.id
            WHERE a.id = assignment_id AND c.lecturer_id = auth.uid()
        )
    );

-- RLS Policies for Grades table
CREATE POLICY "Students can view their own grades" ON public.grades
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can view grades in their courses" ON public.grades
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Lecturers can create grades in their courses" ON public.grades
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

CREATE POLICY "Lecturers can update grades in their courses" ON public.grades
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- RLS Policies for Chat tables
CREATE POLICY "Users can view conversations they participate in" ON public.chat_conversations
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.chat_participants
            WHERE conversation_id = id AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can create conversations" ON public.chat_conversations
    FOR INSERT WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can view messages in their conversations" ON public.chat_messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.chat_participants
            WHERE conversation_id = conversation_id AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can send messages in their conversations" ON public.chat_messages
    FOR INSERT WITH CHECK (sender_id = auth.uid());

CREATE POLICY "Users can update their own messages" ON public.chat_messages
    FOR UPDATE USING (sender_id = auth.uid());

-- RLS Policies for Notifications table
CREATE POLICY "Users can view their own notifications" ON public.notifications
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update their own notifications" ON public.notifications
    FOR UPDATE USING (user_id = auth.uid());

-- RLS Policies for Course Materials table
CREATE POLICY "Anyone can view public course materials" ON public.course_materials
    FOR SELECT USING (is_public = true);

CREATE POLICY "Lecturers can manage materials in their courses" ON public.course_materials
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- RLS Policies for Attendance table
CREATE POLICY "Students can view their own attendance" ON public.attendance
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can manage attendance in their courses" ON public.attendance
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- Create function to handle user creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, email, full_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
        COALESCE(NEW.raw_user_meta_data->>'role', 'student')::user_role
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for new user creation (drop and recreate to avoid conflicts)
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Create function to get user role
CREATE OR REPLACE FUNCTION public.get_user_role(user_id UUID)
RETURNS user_role AS $$
BEGIN
    RETURN (
        SELECT role FROM public.users WHERE id = user_id
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;

-- Create sample data only if it doesn't exist
DO $$ 
BEGIN
    -- Check if sample users exist
    IF NOT EXISTS (SELECT 1 FROM public.users WHERE email = 'admin@lms.com') THEN
        INSERT INTO public.users (id, email, full_name, role, department) VALUES
            ('00000000-0000-0000-0000-000000000001', 'admin@lms.com', 'System Admin', 'admin', 'IT'),
            ('00000000-0000-0000-0000-000000000002', 'lecturer@lms.com', 'Dr. John Smith', 'lecturer', 'Computer Science'),
            ('00000000-0000-0000-0000-000000000003', 'student@lms.com', 'Alice Johnson', 'student', 'Computer Science');
    END IF;

    -- Check if sample course exists
    IF NOT EXISTS (SELECT 1 FROM public.courses WHERE code = 'CS101') THEN
        INSERT INTO public.courses (id, title, code, description, lecturer_id) VALUES
            ('00000000-0000-0000-0000-000000000001', 'Introduction to Programming', 'CS101', 'Basic programming concepts', '00000000-0000-0000-0000-000000000002');
    END IF;

    -- Check if sample enrollment exists
    IF NOT EXISTS (SELECT 1 FROM public.enrollments WHERE student_id = '00000000-0000-0000-0000-000000000003') THEN
        INSERT INTO public.enrollments (student_id, course_id, status) VALUES
            ('00000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000001', 'active');
    END IF;
END $$;

-- Print success message
DO $$
BEGIN
    RAISE NOTICE '✅ Database setup completed successfully!';
    RAISE NOTICE '📊 Tables created/verified: users, courses, enrollments, assignments, submissions, grades, chat_conversations, chat_participants, chat_messages, notifications, course_materials, attendance';
    RAISE NOTICE '🔐 RLS policies applied for security';
    RAISE NOTICE '📝 Sample data created for testing';
END $$;
