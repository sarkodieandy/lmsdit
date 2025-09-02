-- SAFE Database Relationship Fix Script
-- This script includes comprehensive error handling and validation
-- Run this in your Supabase SQL Editor to safely resolve relationship conflicts

-- Enable transaction safety
BEGIN;

-- Create a temporary log table to track what we're doing
CREATE TEMP TABLE IF NOT EXISTS fix_log (
    step TEXT,
    message TEXT,
    timestamp TIMESTAMP DEFAULT NOW()
);

-- Function to log our progress
CREATE OR REPLACE FUNCTION log_step(step_name TEXT, message TEXT)
RETURNS VOID AS $$
BEGIN
    INSERT INTO fix_log (step, message) VALUES (step_name, message);
    RAISE NOTICE 'Step %: %', step_name, message;
END;
$$ LANGUAGE plpgsql;

-- Step 1: Validate current database state
DO $$
BEGIN
    PERFORM log_step('VALIDATION', 'Starting database validation...');
    
    -- Check if required tables exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'users') THEN
        RAISE EXCEPTION 'Users table does not exist. Please ensure your database is properly set up.';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'courses') THEN
        RAISE EXCEPTION 'Courses table does not exist. Please ensure your database is properly set up.';
    END IF;
    
    PERFORM log_step('VALIDATION', 'Basic table validation passed');
    
    -- Check if we have any data to preserve
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        PERFORM log_step('VALIDATION', 'Assignments table exists - will preserve existing data');
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        PERFORM log_step('VALIDATION', 'Submissions table exists - will preserve existing data');
    END IF;
END $$;

-- Step 2: Safely check and log current foreign key constraints
DO $$
DECLARE
    constraint_record RECORD;
BEGIN
    PERFORM log_step('ANALYSIS', 'Analyzing current foreign key constraints...');
    
    FOR constraint_record IN 
        SELECT 
            tc.constraint_name,
            tc.table_name, 
            kcu.column_name, 
            ccu.table_name AS foreign_table_name,
            ccu.column_name AS foreign_column_name
        FROM 
            information_schema.table_constraints AS tc 
            JOIN information_schema.key_column_usage AS kcu
              ON tc.constraint_name = kcu.constraint_name
            JOIN information_schema.constraint_column_usage AS ccu
              ON ccu.constraint_name = tc.constraint_name
        WHERE tc.constraint_type = 'FOREIGN KEY' 
            AND tc.table_name IN ('assignments', 'submissions', 'courses')
        ORDER BY tc.table_name, kcu.column_name
    LOOP
        PERFORM log_step('ANALYSIS', 
            format('Found constraint: %s.%s -> %s.%s (%s)', 
                constraint_record.table_name, 
                constraint_record.column_name,
                constraint_record.foreign_table_name, 
                constraint_record.foreign_column_name,
                constraint_record.constraint_name
            )
        );
    END LOOP;
END $$;

-- Step 3: Safely create or update assignments table
DO $$
BEGIN
    PERFORM log_step('ASSIGNMENTS', 'Setting up assignments table...');
    
    -- Create assignments table if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        CREATE TABLE assignments (
            id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
            course_id UUID,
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
        PERFORM log_step('ASSIGNMENTS', 'Created new assignments table');
    ELSE
        PERFORM log_step('ASSIGNMENTS', 'Assignments table already exists - checking structure');
        
        -- Add missing columns safely
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'course_id') THEN
            ALTER TABLE assignments ADD COLUMN course_id UUID;
            PERFORM log_step('ASSIGNMENTS', 'Added course_id column');
        END IF;
        
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'has_submissions') THEN
            ALTER TABLE assignments ADD COLUMN has_submissions BOOLEAN DEFAULT false;
            PERFORM log_step('ASSIGNMENTS', 'Added has_submissions column');
        END IF;
        
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'allowed_file_types') THEN
            ALTER TABLE assignments ADD COLUMN allowed_file_types TEXT[] DEFAULT ARRAY['pdf', 'doc', 'docx', 'txt', 'zip', 'rar'];
            PERFORM log_step('ASSIGNMENTS', 'Added allowed_file_types column');
        END IF;
        
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'assignments' AND column_name = 'max_file_size') THEN
            ALTER TABLE assignments ADD COLUMN max_file_size BIGINT DEFAULT 10485760;
            PERFORM log_step('ASSIGNMENTS', 'Added max_file_size column');
        END IF;
    END IF;
END $$;

-- Step 4: Safely handle foreign key constraints for assignments
DO $$
DECLARE
    constraint_name TEXT;
BEGIN
    PERFORM log_step('CONSTRAINTS', 'Setting up foreign key constraints for assignments...');
    
    -- First, drop any existing problematic constraints
    FOR constraint_name IN 
        SELECT tc.constraint_name
        FROM information_schema.table_constraints tc
        WHERE tc.table_name = 'assignments' 
            AND tc.constraint_type = 'FOREIGN KEY'
            AND tc.constraint_name LIKE '%course%'
    LOOP
        EXECUTE format('ALTER TABLE assignments DROP CONSTRAINT IF EXISTS %I', constraint_name);
        PERFORM log_step('CONSTRAINTS', format('Dropped constraint: %s', constraint_name));
    END LOOP;
    
    -- Add the correct constraint only if it doesn't exist
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'assignments' 
        AND constraint_name = 'assignments_course_id_fkey'
    ) THEN
        ALTER TABLE assignments 
        ADD CONSTRAINT assignments_course_id_fkey 
        FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE SET NULL;
        PERFORM log_step('CONSTRAINTS', 'Added assignments_course_id_fkey constraint');
    ELSE
        PERFORM log_step('CONSTRAINTS', 'assignments_course_id_fkey constraint already exists');
    END IF;
END $$;

-- Step 5: Safely create submissions table
DO $$
BEGIN
    PERFORM log_step('SUBMISSIONS', 'Setting up submissions table...');
    
    -- Create submissions table if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        CREATE TABLE submissions (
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
        PERFORM log_step('SUBMISSIONS', 'Created new submissions table');
    ELSE
        PERFORM log_step('SUBMISSIONS', 'Submissions table already exists - checking structure');
        
        -- Add missing columns safely
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'submissions' AND column_name = 'grade') THEN
            ALTER TABLE submissions ADD COLUMN grade DECIMAL(5,2);
            PERFORM log_step('SUBMISSIONS', 'Added grade column');
        END IF;
        
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'submissions' AND column_name = 'feedback') THEN
            ALTER TABLE submissions ADD COLUMN feedback TEXT;
            PERFORM log_step('SUBMISSIONS', 'Added feedback column');
        END IF;
    END IF;
END $$;

-- Step 6: Safely add foreign key constraints for submissions
DO $$
BEGIN
    PERFORM log_step('SUBMISSIONS_CONSTRAINTS', 'Setting up foreign key constraints for submissions...');
    
    -- Add foreign key to assignments
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'submissions' 
        AND constraint_name = 'submissions_assignment_id_fkey'
    ) THEN
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_assignment_id_fkey 
        FOREIGN KEY (assignment_id) REFERENCES assignments(id) ON DELETE CASCADE;
        PERFORM log_step('SUBMISSIONS_CONSTRAINTS', 'Added submissions_assignment_id_fkey constraint');
    END IF;
    
    -- Add foreign key to users (students)
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'submissions' 
        AND constraint_name = 'submissions_student_id_fkey'
    ) THEN
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_student_id_fkey 
        FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE;
        PERFORM log_step('SUBMISSIONS_CONSTRAINTS', 'Added submissions_student_id_fkey constraint');
    END IF;
    
    -- Add foreign key to users (graders) - nullable
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'submissions' 
        AND constraint_name = 'submissions_graded_by_fkey'
    ) THEN
        ALTER TABLE submissions 
        ADD CONSTRAINT submissions_graded_by_fkey 
        FOREIGN KEY (graded_by) REFERENCES users(id) ON DELETE SET NULL;
        PERFORM log_step('SUBMISSIONS_CONSTRAINTS', 'Added submissions_graded_by_fkey constraint');
    END IF;
END $$;

-- Step 7: Create indexes safely
DO $$
BEGIN
    PERFORM log_step('INDEXES', 'Creating performance indexes...');
    
    CREATE INDEX IF NOT EXISTS idx_submissions_assignment_id ON submissions(assignment_id);
    CREATE INDEX IF NOT EXISTS idx_submissions_student_id ON submissions(student_id);
    CREATE INDEX IF NOT EXISTS idx_submissions_status ON submissions(status);
    CREATE INDEX IF NOT EXISTS idx_submissions_submitted_at ON submissions(submitted_at);
    
    -- Add indexes for assignments table
    CREATE INDEX IF NOT EXISTS idx_assignments_course_id ON assignments(course_id);
    CREATE INDEX IF NOT EXISTS idx_assignments_is_published ON assignments(is_published);
    CREATE INDEX IF NOT EXISTS idx_assignments_due_date ON assignments(due_date);
    
    PERFORM log_step('INDEXES', 'All indexes created successfully');
END $$;

-- Step 8: Enable Row Level Security safely
DO $$
BEGIN
    PERFORM log_step('RLS', 'Setting up Row Level Security...');
    
    -- Enable RLS on submissions table
    ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;
    
    -- Drop existing policies safely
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
    
    PERFORM log_step('RLS', 'RLS policies created successfully');
END $$;

-- Step 9: Create utility functions safely
DO $$
BEGIN
    PERFORM log_step('FUNCTIONS', 'Setting up utility functions...');
    
    -- Create function to update updated_at timestamp
    CREATE OR REPLACE FUNCTION update_submissions_updated_at()
    RETURNS TRIGGER AS $$
    BEGIN
        NEW.updated_at = NOW();
        RETURN NEW;
    END;
    $$ LANGUAGE plpgsql;
    
    -- Create trigger safely
    DROP TRIGGER IF EXISTS update_submissions_updated_at ON submissions;
    CREATE TRIGGER update_submissions_updated_at
        BEFORE UPDATE ON submissions
        FOR EACH ROW
        EXECUTE FUNCTION update_submissions_updated_at();
    
    PERFORM log_step('FUNCTIONS', 'Utility functions created successfully');
END $$;

-- Step 10: Final validation
DO $$
BEGIN
    PERFORM log_step('VALIDATION', 'Performing final validation...');
    
    -- Check if all required tables exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        RAISE EXCEPTION 'Assignments table was not created successfully';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        RAISE EXCEPTION 'Submissions table was not created successfully';
    END IF;
    
    -- Check if foreign key constraints exist
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'assignments' 
        AND constraint_name = 'assignments_course_id_fkey'
    ) THEN
        RAISE EXCEPTION 'Assignments foreign key constraint was not created successfully';
    END IF;
    
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'submissions' 
        AND constraint_name = 'submissions_assignment_id_fkey'
    ) THEN
        RAISE EXCEPTION 'Submissions assignment foreign key constraint was not created successfully';
    END IF;
    
    PERFORM log_step('VALIDATION', 'All validations passed successfully!');
END $$;

-- Step 11: Show final summary
SELECT 
    'DATABASE FIX COMPLETED SUCCESSFULLY' as status,
    COUNT(*) as tables_created,
    (SELECT COUNT(*) FROM fix_log) as steps_completed
FROM information_schema.tables 
WHERE table_name IN ('assignments', 'submissions');

-- Show what we accomplished
SELECT 
    step,
    message,
    timestamp
FROM fix_log 
ORDER BY timestamp;

-- Show final table structure
SELECT 
    table_name, 
    column_name, 
    data_type, 
    is_nullable, 
    column_default
FROM information_schema.columns 
WHERE table_name IN ('assignments', 'submissions')
ORDER BY table_name, ordinal_position;

-- Show final foreign key constraints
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
    AND tc.table_name IN ('assignments', 'submissions')
ORDER BY tc.table_name, kcu.column_name;

-- If everything looks good, commit the transaction
COMMIT;

-- Clean up temporary table
DROP TABLE IF EXISTS fix_log;

-- Final success message
SELECT '🎉 Database relationships fixed successfully! Your assignment submission system should now work.' as message;
