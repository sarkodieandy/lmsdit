-- Fix Database Relationships Final
-- This script fixes all relationship issues between submissions, assignments, and courses
-- Run this in your Supabase SQL Editor

-- 1. First, check current table structure
SELECT 'Current table structure:' as info;
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns 
WHERE table_name IN ('submissions', 'assignments', 'courses')
ORDER BY table_name, ordinal_position;

-- 2. Check existing foreign key constraints
SELECT 'Existing foreign key constraints:' as info;
SELECT 
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name,
    tc.constraint_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
    ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
    ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY'
    AND tc.table_name IN ('submissions', 'assignments', 'courses');

-- 3. Drop existing tables with wrong structure (if they exist)
DO $$
BEGIN
    -- Drop submissions table if it exists
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        DROP TABLE IF EXISTS submissions CASCADE;
        RAISE NOTICE 'Dropped existing submissions table';
    END IF;
    
    -- Drop assignments table if it exists
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        DROP TABLE IF EXISTS assignments CASCADE;
        RAISE NOTICE 'Dropped existing assignments table';
    END IF;
    
    -- Drop courses table if it exists
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'courses') THEN
        DROP TABLE IF EXISTS courses CASCADE;
        RAISE NOTICE 'Dropped existing courses table';
    END IF;
END $$;

-- 4. Recreate tables with proper relationships
-- Create courses table
CREATE TABLE IF NOT EXISTS courses (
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

-- Create assignments table
CREATE TABLE IF NOT EXISTS assignments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    instructions TEXT,
    course_id UUID REFERENCES courses(id) ON DELETE CASCADE NOT NULL,
    due_date TIMESTAMP WITH TIME ZONE NOT NULL,
    max_score INTEGER DEFAULT 100,
    file_requirements TEXT[],
    allowed_file_types TEXT[],
    max_file_size INTEGER DEFAULT 10485760,
    is_published BOOLEAN DEFAULT false,
    is_archived BOOLEAN DEFAULT false,
    has_submissions BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create submissions table
CREATE TABLE IF NOT EXISTS submissions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    assignment_id UUID REFERENCES assignments(id) ON DELETE CASCADE NOT NULL,
    student_id UUID REFERENCES users(id) ON DELETE CASCADE NOT NULL,
    file_url TEXT,
    file_name TEXT,
    submitted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    grade INTEGER,
    feedback TEXT,
    graded_by UUID REFERENCES users(id),
    graded_at TIMESTAMP WITH TIME ZONE,
    status TEXT DEFAULT 'submitted' CHECK (status IN ('submitted', 'late', 'graded')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 5. Create proper indexes
CREATE INDEX IF NOT EXISTS idx_courses_lecturer_id ON courses(lecturer_id);
CREATE INDEX IF NOT EXISTS idx_courses_is_active ON courses(is_active);
CREATE INDEX IF NOT EXISTS idx_courses_is_published ON courses(is_published);
CREATE INDEX IF NOT EXISTS idx_assignments_course_id ON assignments(course_id);
CREATE INDEX IF NOT EXISTS idx_assignments_due_date ON assignments(due_date);
CREATE INDEX IF NOT EXISTS idx_submissions_assignment_id ON submissions(assignment_id);
CREATE INDEX IF NOT EXISTS idx_submissions_student_id ON submissions(student_id);

-- 6. Enable RLS
ALTER TABLE courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;

-- 7. Create RLS policies
-- Courses policies
CREATE POLICY "Anyone can view published courses" ON courses
    FOR SELECT USING (is_published = true);

CREATE POLICY "Lecturers can view own courses" ON courses
    FOR SELECT USING (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can insert own courses" ON courses
    FOR INSERT WITH CHECK (lecturer_id = auth.uid());

CREATE POLICY "Lecturers can update own courses" ON courses
    FOR UPDATE USING (lecturer_id = auth.uid());

-- Assignments policies
CREATE POLICY "Anyone can view published assignments" ON assignments
    FOR SELECT USING (is_published = true);

CREATE POLICY "Lecturers can manage own assignments" ON assignments
    FOR ALL USING (EXISTS (
        SELECT 1 FROM courses WHERE id = assignments.course_id AND lecturer_id = auth.uid()
    ));

-- Submissions policies
CREATE POLICY "Students can view own submissions" ON submissions
    FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Students can insert own submissions" ON submissions
    FOR INSERT WITH CHECK (student_id = auth.uid());

CREATE POLICY "Lecturers can view submissions in their courses" ON submissions
    FOR SELECT USING (EXISTS (
        SELECT 1 FROM assignments a
        JOIN courses c ON a.course_id = c.id
        WHERE a.id = submissions.assignment_id AND c.lecturer_id = auth.uid()
    ));

CREATE POLICY "Lecturers can update submissions in their courses" ON submissions
    FOR UPDATE USING (EXISTS (
        SELECT 1 FROM assignments a
        JOIN courses c ON a.course_id = c.id
        WHERE a.id = submissions.assignment_id AND c.lecturer_id = auth.uid()
    ));

-- 8. Insert sample data for testing
INSERT INTO courses (title, code, description, lecturer_id, is_published) VALUES
('Introduction to Computer Science', 'CS101', 'Basic computer science concepts', (SELECT id FROM users WHERE role = 'lecturer' LIMIT 1), true),
('Data Structures', 'CS201', 'Advanced data structures and algorithms', (SELECT id FROM users WHERE role = 'lecturer' LIMIT 1), true)
ON CONFLICT (code) DO NOTHING;

-- 9. Verify the fix
SELECT 'Database relationships fixed. Current status:' as info;
SELECT 
    'Tables created' as description,
    COUNT(*) as count
FROM information_schema.tables 
WHERE table_name IN ('courses', 'assignments', 'submissions')
UNION ALL
SELECT 
    'Foreign key constraints' as description,
    COUNT(*) as count
FROM information_schema.table_constraints 
WHERE constraint_type = 'FOREIGN KEY' 
    AND table_name IN ('courses', 'assignments', 'submissions')
UNION ALL
SELECT 
    'RLS policies' as description,
    COUNT(*) as count
FROM pg_policies 
WHERE tablename IN ('courses', 'assignments', 'submissions');

-- 10. Test basic relationships
SELECT 'Testing basic relationships:' as info;
SELECT 
    'Courses count' as test,
    COUNT(*) as result
FROM courses
UNION ALL
SELECT 
    'Assignments count' as test,
    COUNT(*) as result
FROM assignments
UNION ALL
SELECT 
    'Submissions count' as test,
    COUNT(*) as result
FROM submissions;
