-- Test Database Relationships
-- Run this after fixing the relationships to verify everything works

-- 1. Test assignments table structure
SELECT 
    column_name, 
    data_type, 
    is_nullable
FROM information_schema.columns 
WHERE table_name = 'assignments' 
ORDER BY ordinal_position;

-- 2. Test submissions table structure
SELECT 
    column_name, 
    data_type, 
    is_nullable
FROM information_schema.columns 
WHERE table_name = 'submissions' 
ORDER BY ordinal_position;

-- 3. Test foreign key constraints
SELECT 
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
    AND tc.table_name IN ('assignments', 'submissions')
ORDER BY tc.table_name, kcu.column_name;

-- 4. Test basic queries (these should work without errors)

-- Test assignments query
SELECT 
    a.id,
    a.title,
    a.course_id,
    c.title as course_title
FROM assignments a
LEFT JOIN courses c ON a.course_id = c.id
LIMIT 5;

-- Test submissions query (if any exist)
SELECT 
    s.id,
    s.assignment_id,
    s.student_id,
    a.title as assignment_title
FROM submissions s
LEFT JOIN assignments a ON s.assignment_id = a.id
LIMIT 5;

-- 5. Test the specific queries that were failing

-- Test student assignments with course info
SELECT 
    a.*,
    c.title as course_title,
    c.code as course_code
FROM assignments a
LEFT JOIN courses c ON a.course_id = c.id
WHERE a.is_published = true
LIMIT 5;

-- Test lecturer assignments with course info
SELECT 
    a.*,
    c.title as course_title,
    c.code as course_code,
    c.lecturer_id
FROM assignments a
LEFT JOIN courses c ON a.course_id = c.id
WHERE c.lecturer_id IS NOT NULL
LIMIT 5;

-- Test submissions with assignment and course info
SELECT 
    s.*,
    a.title as assignment_title,
    a.max_score,
    c.title as course_title
FROM submissions s
LEFT JOIN assignments a ON s.assignment_id = a.id
LEFT JOIN courses c ON a.course_id = c.id
LIMIT 5;

-- 6. Verify RLS policies exist
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies 
WHERE tablename IN ('assignments', 'submissions')
ORDER BY tablename, policyname;
