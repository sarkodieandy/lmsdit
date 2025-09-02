-- Fix Database Relationships and Clean Up Duplicate Constraints
-- Run this script in your Supabase SQL Editor to resolve the relationship conflicts

-- 1. First, let's check what foreign key constraints exist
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
      AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage AS ccu
      ON ccu.constraint_name = tc.constraint_name
      AND ccu.table_schema = tc.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY' 
    AND tc.table_name IN ('assignments', 'submissions', 'courses')
ORDER BY tc.table_name, kcu.column_name;

-- 2. Drop duplicate foreign key constraints for assignments table
-- (Keep only one relationship between assignments and courses)

-- First, let's see what constraints exist on assignments table
SELECT 
    tc.constraint_name,
    kcu.column_name,
    ccu.table_name AS foreign_table_name
FROM 
    information_schema.table_constraints AS tc 
    JOIN information_schema.key_column_usage AS kcu
      ON tc.constraint_name = kcu.constraint_name
    JOIN information_schema.constraint_column_usage AS ccu
      ON ccu.constraint_name = tc.constraint_name
WHERE tc.constraint_type = 'FOREIGN KEY' 
    AND tc.table_name = 'assignments'
    AND ccu.table_name = 'courses';

-- 3. Drop the duplicate constraint (keep the one with the shorter name)
-- Replace 'fk_assignments_course' with the actual duplicate constraint name from step 2
-- ALTER TABLE assignments DROP CONSTRAINT IF EXISTS fk_assignments_course;

-- 4. Ensure the assignments table has the correct structure
-- Check if assignments table exists and has the right columns
DO $$ 
BEGIN
    -- Create assignments table if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        CREATE TABLE assignments (
            id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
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
            updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
        );
        RAISE NOTICE 'Created assignments table';
    END IF;
    
    -- Add missing columns if they don't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'course_id') THEN
        ALTER TABLE assignments ADD COLUMN course_id UUID;
        RAISE NOTICE 'Added course_id column to assignments';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'has_submissions') THEN
        ALTER TABLE assignments ADD COLUMN has_submissions BOOLEAN DEFAULT false;
        RAISE NOTICE 'Added has_submissions column to assignments';
    END IF;
END $$;

-- 5. Ensure proper foreign key constraint (only one)
DO $$ 
BEGIN
    -- Drop any existing foreign key constraints on course_id
    IF EXISTS (SELECT 1 FROM information_schema.table_constraints 
               WHERE table_name = 'assignments' 
               AND constraint_type = 'FOREIGN KEY'
               AND constraint_name LIKE '%course%') THEN
        
        -- Get the constraint name and drop it
        EXECUTE (
            'ALTER TABLE assignments DROP CONSTRAINT ' || 
            (SELECT constraint_name FROM information_schema.table_constraints 
             WHERE table_name = 'assignments' 
             AND constraint_type = 'FOREIGN KEY'
             AND constraint_name LIKE '%course%'
             LIMIT 1)
        );
        RAISE NOTICE 'Dropped existing course foreign key constraint';
    END IF;
    
    -- Add the correct foreign key constraint
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints 
                   WHERE table_name = 'assignments' 
                   AND constraint_type = 'FOREIGN KEY'
                   AND constraint_name = 'assignments_course_id_fkey') THEN
        
        ALTER TABLE assignments 
        ADD CONSTRAINT assignments_course_id_fkey 
        FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE;
        RAISE NOTICE 'Added assignments_course_id_fkey constraint';
    END IF;
END $$;

-- 6. Create submissions table if it doesn't exist
CREATE TABLE IF NOT EXISTS submissions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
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
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 7. Add foreign key constraints for submissions table
DO $$ 
BEGIN
    -- Add foreign key to assignments
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints 
                   WHERE table_name = 'submissions' 
                   AND constraint_name = 'submissions_assignment_id_fkey') THEN
        
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_assignment_id_fkey 
        FOREIGN KEY (assignment_id) REFERENCES assignments(id) ON DELETE CASCADE;
        RAISE NOTICE 'Added submissions_assignment_id_fkey constraint';
    END IF;
    
    -- Add foreign key to users (students)
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints 
                   WHERE table_name = 'submissions' 
                   AND constraint_name = 'submissions_student_id_fkey') THEN
        
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_student_id_fkey 
        FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE;
        RAISE NOTICE 'Added submissions_student_id_fkey constraint';
    END IF;
    
    -- Add foreign key to users (graders)
    IF NOT EXISTS (SELECT 1 FROM information_schema.table_constraints 
                   WHERE table_name = 'submissions' 
                   AND constraint_name = 'submissions_graded_by_fkey') THEN
        
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_graded_by_fkey 
        FOREIGN KEY (graded_by) REFERENCES users(id) ON DELETE SET NULL;
        RAISE NOTICE 'Added submissions_graded_by_fkey constraint';
    END IF;
END $$;

-- 8. Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_submissions_assignment_id ON submissions(assignment_id);
CREATE INDEX IF NOT EXISTS idx_submissions_student_id ON submissions(student_id);
CREATE INDEX IF NOT EXISTS idx_submissions_status ON submissions(status);
CREATE INDEX IF NOT EXISTS idx_submissions_submitted_at ON submissions(submitted_at);

-- 9. Enable Row Level Security (RLS)
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;

-- 10. Create RLS policies for submissions
DO $$ 
BEGIN
    -- Drop existing policies if they exist
    DROP POLICY IF EXISTS "Students can view own submissions" ON submissions;
    DROP POLICY IF EXISTS "Students can insert own submissions" ON submissions;
    DROP POLICY IF EXISTS "Students can update own submissions" ON submissions;
    DROP POLICY IF EXISTS "Lecturers can view submissions for their assignments" ON submissions;
    DROP POLICY IF EXISTS "Lecturers can grade submissions" ON submissions;
    
    -- Create new policies
    CREATE POLICY "Students can view own submissions" ON submissions
        FOR SELECT USING (auth.uid() = student_id);
    
    CREATE POLICY "Students can insert own submissions" ON submissions
        FOR INSERT WITH CHECK (auth.uid() = student_id);
    
    CREATE POLICY "Students can update own submissions" ON submissions
        FOR UPDATE USING (auth.uid() = student_id AND status = 'submitted');
    
    CREATE POLICY "Lecturers can view submissions for their assignments" ON submissions
        FOR SELECT USING (
            EXISTS (
                SELECT 1 FROM assignments a 
                WHERE a.id = submissions.assignment_id 
                AND a.lecturer_id = auth.uid()
            )
        );
    
    CREATE POLICY "Lecturers can grade submissions" ON submissions
        FOR UPDATE USING (
            EXISTS (
                SELECT 1 FROM assignments a 
                WHERE a.id = submissions.assignment_id 
                AND a.lecturer_id = auth.uid()
            )
        );
    
    RAISE NOTICE 'Created RLS policies for submissions table';
END $$;

-- 11. Create function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_submissions_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 12. Create trigger to automatically update updated_at
DROP TRIGGER IF EXISTS update_submissions_updated_at ON submissions;
CREATE TRIGGER update_submissions_updated_at
    BEFORE UPDATE ON submissions
    FOR EACH ROW
    EXECUTE FUNCTION update_submissions_updated_at();

-- 13. Verify the final structure
SELECT 
    table_name, 
    column_name, 
    data_type, 
    is_nullable, 
    column_default
FROM information_schema.columns 
WHERE table_name IN ('assignments', 'submissions', 'courses')
ORDER BY table_name, ordinal_position;

-- 14. Verify foreign key constraints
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
      AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage AS ccu
      ON ccu.constraint_name = tc.constraint_name
      AND ccu.table_schema = tc.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY' 
    AND tc.table_name IN ('assignments', 'submissions')
ORDER BY tc.table_name, kcu.column_name;

-- 15. Test the relationships
-- This should work without errors now
SELECT 
    a.id as assignment_id,
    a.title,
    c.title as course_title,
    COUNT(s.id) as submission_count
FROM assignments a
LEFT JOIN courses c ON a.course_id = c.id
LEFT JOIN submissions s ON a.id = s.assignment_id
GROUP BY a.id, a.title, c.title
LIMIT 5;
