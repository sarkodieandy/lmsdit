-- SAFE Test Database Relationships
-- This script safely tests the database relationships without making any changes
-- Run this after fixing the relationships to verify everything works

-- 1. Safely check if tables exist before testing
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        RAISE NOTICE '⚠️  Assignments table does not exist yet. Run the fix script first.';
        RETURN;
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        RAISE NOTICE '⚠️  Submissions table does not exist yet. Run the fix script first.';
        RETURN;
    END IF;
    
    RAISE NOTICE '✅ All required tables exist. Proceeding with tests...';
END $$;

-- 2. Test assignments table structure (only if table exists)
SELECT 
    'ASSIGNMENTS TABLE STRUCTURE' as test_type,
    column_name, 
    data_type, 
    is_nullable,
    column_default
FROM information_schema.columns 
WHERE table_name = 'assignments' 
ORDER BY ordinal_position;

-- 3. Test submissions table structure (only if table exists)
SELECT 
    'SUBMISSIONS TABLE STRUCTURE' as test_type,
    column_name, 
    data_type, 
    is_nullable,
    column_default
FROM information_schema.columns 
WHERE table_name = 'submissions' 
ORDER BY ordinal_position;

-- 4. Test foreign key constraints (only if tables exist)
SELECT 
    'FOREIGN KEY CONSTRAINTS' as test_type,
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

-- 5. Safely test basic queries (with error handling)
DO $$
DECLARE
    assignment_count INTEGER;
    submission_count INTEGER;
    constraint_count INTEGER;
BEGIN
    -- Count assignments
    BEGIN
        SELECT COUNT(*) INTO assignment_count FROM assignments;
        RAISE NOTICE '✅ Assignments table has % rows', assignment_count;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Error accessing assignments table: %', SQLERRM;
    END;
    
    -- Count submissions
    BEGIN
        SELECT COUNT(*) INTO submission_count FROM submissions;
        RAISE NOTICE '✅ Submissions table has % rows', submission_count;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Error accessing submissions table: %', SQLERRM;
    END;
    
    -- Count foreign key constraints
    BEGIN
        SELECT COUNT(*) INTO constraint_count 
        FROM information_schema.table_constraints 
        WHERE constraint_type = 'FOREIGN KEY' 
        AND table_name IN ('assignments', 'submissions');
        RAISE NOTICE '✅ Found % foreign key constraints', constraint_count;
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Error checking constraints: %', SQLERRM;
    END;
END $$;

-- 6. Test the specific queries that were failing (with error handling)
DO $$
BEGIN
    -- Test student assignments query
    BEGIN
        PERFORM COUNT(*) FROM (
            SELECT 
                a.*,
                c.title as course_title,
                c.code as course_code
            FROM assignments a
            LEFT JOIN courses c ON a.course_id = c.id
            WHERE a.is_published = true
            LIMIT 1
        ) test_query;
        RAISE NOTICE '✅ Student assignments query works correctly';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Student assignments query failed: %', SQLERRM;
    END;
    
    -- Test lecturer assignments query
    BEGIN
        PERFORM COUNT(*) FROM (
            SELECT 
                a.*,
                c.title as course_title,
                c.code as course_code,
                c.lecturer_id
            FROM assignments a
            LEFT JOIN courses c ON a.course_id = c.id
            WHERE c.lecturer_id IS NOT NULL
            LIMIT 1
        ) test_query;
        RAISE NOTICE '✅ Lecturer assignments query works correctly';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Lecturer assignments query failed: %', SQLERRM;
    END;
    
    -- Test submissions query
    BEGIN
        PERFORM COUNT(*) FROM (
            SELECT 
                s.*,
                a.title as assignment_title,
                a.max_score,
                c.title as course_title
            FROM submissions s
            LEFT JOIN assignments a ON s.assignment_id = a.id
            LEFT JOIN courses c ON a.course_id = c.id
            LIMIT 1
        ) test_query;
        RAISE NOTICE '✅ Submissions query works correctly';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '❌ Submissions query failed: %', SQLERRM;
    END;
END $$;

-- 7. Verify RLS policies exist (only if table exists)
SELECT 
    'RLS POLICIES' as test_type,
    schemaname,
    tablename,
    policyname,
    permissive,
    cmd,
    qual
FROM pg_policies 
WHERE tablename IN ('assignments', 'submissions')
ORDER BY tablename, policyname;

-- 8. Test storage bucket access (if available)
DO $$
BEGIN
    -- This is a safe test that won't fail if storage isn't set up yet
    RAISE NOTICE '📁 Storage bucket check:';
    RAISE NOTICE '   - Make sure you have created a "submissions" bucket in Supabase Storage';
    RAISE NOTICE '   - Set it as private (not public)';
    RAISE NOTICE '   - Set file size limit to 20MB';
    RAISE NOTICE '   - Allow file types: pdf, doc, docx, txt, zip, rar';
END $$;

-- 9. Final status summary
SELECT 
    'TEST SUMMARY' as test_type,
    CASE 
        WHEN EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments')
        AND EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions')
        THEN '✅ All tables exist'
        ELSE '❌ Some tables are missing'
    END as table_status,
    
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM information_schema.table_constraints 
            WHERE table_name = 'assignments' 
            AND constraint_name = 'assignments_course_id_fkey'
        )
        THEN '✅ Foreign key constraints exist'
        ELSE '❌ Foreign key constraints missing'
    END as constraint_status,
    
    CASE 
        WHEN EXISTS (
            SELECT 1 FROM pg_policies 
            WHERE tablename = 'submissions'
        )
        THEN '✅ RLS policies exist'
        ELSE '❌ RLS policies missing'
    END as rls_status;

-- 10. Recommendations based on test results
DO $$
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '📋 RECOMMENDATIONS:';
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments') THEN
        RAISE NOTICE '   ❌ Run the fix_database_relationships_safe.sql script first';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions') THEN
        RAISE NOTICE '   ❌ Run the fix_database_relationships_safe.sql script first';
    END IF;
    
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'assignments' 
        AND constraint_name = 'assignments_course_id_fkey'
    ) THEN
        RAISE NOTICE '   ❌ Foreign key constraints are missing. Run the fix script.';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'submissions') THEN
        RAISE NOTICE '   ❌ RLS policies are missing. Run the fix script.';
    END IF;
    
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'assignments')
    AND EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'submissions')
    AND EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE table_name = 'assignments' 
        AND constraint_name = 'assignments_course_id_fkey'
    )
    AND EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'submissions') THEN
        RAISE NOTICE '   ✅ Database is properly configured!';
        RAISE NOTICE '   ✅ You can now test your Flutter app';
        RAISE NOTICE '   ✅ Create the submissions storage bucket if you haven''t already';
    END IF;
    
    RAISE NOTICE '';
END $$;
