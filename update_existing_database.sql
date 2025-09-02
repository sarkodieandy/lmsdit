-- Update Existing LMS Database to Enhanced Structure
-- This script safely updates your existing database without losing data
-- Run this in your Supabase SQL Editor

-- 1. Add missing columns to existing tables (only if they don't exist)
DO $$ 
BEGIN
    -- Add missing columns to users table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'last_login') THEN
        ALTER TABLE public.users ADD COLUMN last_login TIMESTAMP WITH TIME ZONE;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'department') THEN
        ALTER TABLE public.users ADD COLUMN department TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'bio') THEN
        ALTER TABLE public.users ADD COLUMN bio TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'phone') THEN
        ALTER TABLE public.users ADD COLUMN phone TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'date_of_birth') THEN
        ALTER TABLE public.users ADD COLUMN date_of_birth DATE;
    END IF;
    
    -- Add missing columns to courses table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'max_students') THEN
        ALTER TABLE public.courses ADD COLUMN max_students INTEGER DEFAULT 50;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'syllabus_url') THEN
        ALTER TABLE public.courses ADD COLUMN syllabus_url TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'course_image_url') THEN
        ALTER TABLE public.courses ADD COLUMN course_image_url TEXT;
    END IF;
    
    -- Add missing columns to assignments table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'lecturer_id') THEN
        ALTER TABLE public.assignments ADD COLUMN lecturer_id UUID REFERENCES public.users(id);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'weight') THEN
        ALTER TABLE public.assignments ADD COLUMN weight DECIMAL(5,2) DEFAULT 100.00;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'status') THEN
        ALTER TABLE public.assignments ADD COLUMN status TEXT DEFAULT 'draft';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'rubric_url') THEN
        ALTER TABLE public.assignments ADD COLUMN rubric_url TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'attachment_urls') THEN
        ALTER TABLE public.assignments ADD COLUMN attachment_urls TEXT[];
    END IF;
    
    -- Add missing columns to submissions table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'submissions' AND column_name = 'attachment_urls') THEN
        ALTER TABLE public.submissions ADD COLUMN attachment_urls TEXT[];
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'submissions' AND column_name = 'submission_text') THEN
        ALTER TABLE public.submissions ADD COLUMN submission_text TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'submissions' AND column_name = 'late_submission') THEN
        ALTER TABLE public.submissions ADD COLUMN late_submission BOOLEAN DEFAULT false;
    END IF;
    
    -- Add missing columns to grades table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'grades' AND column_name = 'feedback') THEN
        ALTER TABLE public.grades ADD COLUMN feedback TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'grades' AND column_name = 'updated_at') THEN
        ALTER TABLE public.grades ADD COLUMN updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
    END IF;
    
    -- Add missing columns to chat_conversations table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'chat_conversations' AND column_name = 'created_by') THEN
        ALTER TABLE public.chat_conversations ADD COLUMN created_by UUID REFERENCES public.users(id);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'chat_conversations' AND column_name = 'is_group_chat') THEN
        ALTER TABLE public.chat_conversations ADD COLUMN is_group_chat BOOLEAN DEFAULT false;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'chat_conversations' AND column_name = 'is_archived') THEN
        ALTER TABLE public.chat_conversations ADD COLUMN is_archived BOOLEAN DEFAULT false;
    END IF;
    
    -- Add missing columns to chat_participants table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'chat_participants' AND column_name = 'is_admin') THEN
        ALTER TABLE public.chat_participants ADD COLUMN is_admin BOOLEAN DEFAULT false;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'chat_participants' AND column_name = 'last_read_at') THEN
        ALTER TABLE public.chat_participants ADD COLUMN last_read_at TIMESTAMP WITH TIME ZONE;
    END IF;
    
    -- Add missing columns to messages table (rename to chat_messages if needed)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'messages' AND column_name = 'edited_at') THEN
        ALTER TABLE public.messages ADD COLUMN edited_at TIMESTAMP WITH TIME ZONE;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'messages' AND column_name = 'is_deleted') THEN
        ALTER TABLE public.messages ADD COLUMN is_deleted BOOLEAN DEFAULT false;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'messages' AND column_name = 'reply_to_id') THEN
        ALTER TABLE public.messages ADD COLUMN reply_to_id UUID REFERENCES public.messages(id);
    END IF;
    
    -- Add missing columns to notifications table
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'notifications' AND column_name = 'read_at') THEN
        ALTER TABLE public.notifications ADD COLUMN read_at TIMESTAMP WITH TIME ZONE;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'notifications' AND column_name = 'action_url') THEN
        ALTER TABLE public.notifications ADD COLUMN action_url TEXT;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'notifications' AND column_name = 'metadata') THEN
        ALTER TABLE public.notifications ADD COLUMN metadata JSONB;
    END IF;
    
END $$;

-- 2. Create missing tables if they don't exist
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

-- 3. Create missing indexes for better performance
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
    CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON public.messages(conversation_id);
    CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON public.messages(sender_id);
    CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- 4. Create updated_at trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- 5. Apply updated_at triggers to existing tables
DO $$ 
BEGIN
    -- Users table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_users_updated_at') THEN
        CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    -- Courses table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_courses_updated_at') THEN
        CREATE TRIGGER update_courses_updated_at BEFORE UPDATE ON public.courses
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    -- Assignments table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_assignments_updated_at') THEN
        CREATE TRIGGER update_assignments_updated_at BEFORE UPDATE ON public.assignments
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    -- Grades table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_grades_updated_at') THEN
        CREATE TRIGGER update_grades_updated_at BEFORE UPDATE ON public.grades
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    -- Chat conversations table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_chat_conversations_updated_at') THEN
        CREATE TRIGGER update_chat_conversations_updated_at BEFORE UPDATE ON public.chat_conversations
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
    -- Submissions table
    IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'update_submissions_updated_at') THEN
        CREATE TRIGGER update_submissions_updated_at BEFORE UPDATE ON public.submissions
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
    
END $$;

-- 6. Enable Row Level Security (RLS) on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.grades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.course_materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lectures ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rubrics ENABLE ROW LEVEL SECURITY;

-- 7. Drop existing policies to avoid conflicts (if any exist)
DO $$ 
BEGIN
    -- Drop policies if they exist (this won't error if they don't exist)
    EXECUTE 'DROP POLICY IF EXISTS "Users can view their own profile" ON public.users';
    EXECUTE 'DROP POLICY IF EXISTS "Users can update their own profile" ON public.users';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can view student profiles in their courses" ON public.users';
    
    EXECUTE 'DROP POLICY IF EXISTS "Anyone can view active courses" ON public.courses';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can create courses" ON public.courses';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can update their own courses" ON public.courses';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can delete their own courses" ON public.courses';
    
    EXECUTE 'DROP POLICY IF EXISTS "Students can view their own enrollments" ON public.enrollments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can view enrollments in their courses" ON public.enrollments';
    EXECUTE 'DROP POLICY IF EXISTS "Students can enroll in courses" ON public.enrollments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can manage enrollments in their courses" ON public.enrollments';
    
    EXECUTE 'DROP POLICY IF EXISTS "Students can view assignments in enrolled courses" ON public.assignments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can view assignments in their courses" ON public.assignments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can create assignments in their courses" ON public.assignments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can update their own assignments" ON public.assignments';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can delete their own assignments" ON public.assignments';
    
    EXECUTE 'DROP POLICY IF EXISTS "Students can view their own submissions" ON public.submissions';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can view submissions in their courses" ON public.submissions';
    EXECUTE 'DROP POLICY IF EXISTS "Students can create submissions" ON public.submissions';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can update submissions in their courses" ON public.submissions';
    
    EXECUTE 'DROP POLICY IF EXISTS "Students can view their own grades" ON public.grades';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can view grades in their courses" ON public.grades';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can create grades in their courses" ON public.grades';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can update grades in their courses" ON public.grades';
    
    EXECUTE 'DROP POLICY IF EXISTS "Users can view conversations they participate in" ON public.chat_conversations';
    EXECUTE 'DROP POLICY IF EXISTS "Users can create conversations" ON public.chat_conversations';
    EXECUTE 'DROP POLICY IF EXISTS "Users can view messages in their conversations" ON public.messages';
    EXECUTE 'DROP POLICY IF EXISTS "Users can send messages in their conversations" ON public.messages';
    EXECUTE 'DROP POLICY IF EXISTS "Users can update their own messages" ON public.messages';
    
    EXECUTE 'DROP POLICY IF EXISTS "Users can view their own notifications" ON public.notifications';
    EXECUTE 'DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications';
    
    EXECUTE 'DROP POLICY IF EXISTS "Anyone can view public course materials" ON public.course_materials';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can manage materials in their courses" ON public.course_materials';
    
    EXECUTE 'DROP POLICY IF EXISTS "Students can view their own attendance" ON public.attendance';
    EXECUTE 'DROP POLICY IF EXISTS "Lecturers can manage attendance in their courses" ON public.attendance';
    
EXCEPTION
    WHEN undefined_object THEN null;
END $$;

-- 8. Create RLS Policies for all tables
-- Users table policies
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

-- Courses table policies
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

-- Enrollments table policies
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

-- Assignments table policies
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

-- Submissions table policies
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

-- Grades table policies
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

-- Chat table policies
CREATE POLICY "Users can view conversations they participate in" ON public.chat_conversations
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.chat_participants
            WHERE conversation_id = id AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can create conversations" ON public.chat_conversations
    FOR INSERT WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can view messages in their conversations" ON public.messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.chat_participants
            WHERE conversation_id = conversation_id AND user_id = auth.uid()
        )
    );

CREATE POLICY "Users can send messages in their conversations" ON public.messages
    FOR INSERT WITH CHECK (sender_id = auth.uid());

CREATE POLICY "Users can update their own messages" ON public.messages
    FOR UPDATE USING (sender_id = auth.uid());

-- Notifications table policies
CREATE POLICY "Users can view their own notifications" ON public.notifications
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update their own notifications" ON public.notifications
    FOR UPDATE USING (user_id = auth.uid());

-- Course materials table policies
CREATE POLICY "Anyone can view public course materials" ON public.course_materials
    FOR SELECT USING (is_public = true);

CREATE POLICY "Lecturers can manage materials in their courses" ON public.course_materials
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- Attendance table policies
CREATE POLICY "Students can view their own attendance" ON public.attendance
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Lecturers can manage attendance in their courses" ON public.attendance
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.courses
            WHERE id = course_id AND lecturer_id = auth.uid()
        )
    );

-- 9. Create function to handle user creation (if it doesn't exist)
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (id, email, full_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
        COALESCE(NEW.raw_user_meta_data->>'role', 'student')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 10. Create trigger for new user creation (drop and recreate to avoid conflicts)
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 11. Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated;

-- 12. Print success message
DO $$
BEGIN
    RAISE NOTICE '✅ Database update completed successfully!';
    RAISE NOTICE '📊 Existing tables updated with new columns and features';
    RAISE NOTICE '🔐 RLS policies applied for security';
    RAISE NOTICE '📝 New tables created: course_materials, attendance';
    RAISE NOTICE '🎯 Your existing data has been preserved';
END $$;
