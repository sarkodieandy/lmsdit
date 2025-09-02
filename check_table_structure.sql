-- Check current table structure
-- Run this first to see what columns exist in your courses table

-- 1. Check if courses table exists and what columns it has
SELECT 
    column_name, 
    data_type, 
    is_nullable, 
    column_default
FROM information_schema.columns 
WHERE table_name = 'courses' 
ORDER BY ordinal_position;

-- 2. If the table exists but has wrong column names, run the fix below
-- (Only run this after checking the current structure above)

-- Fix column names if they don't match expected schema
-- This will rename existing columns to match the expected names

-- Rename columns if they exist with different names
DO $$ 
BEGIN
    -- Check and rename isActive to is_active
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'isActive') THEN
        ALTER TABLE courses RENAME COLUMN "isActive" TO is_active;
        RAISE NOTICE 'Renamed isActive to is_active';
    END IF;
    
    -- Check and rename isPublished to is_published
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'isPublished') THEN
        ALTER TABLE courses RENAME COLUMN "isPublished" TO is_published;
        RAISE NOTICE 'Renamed isPublished to is_published';
    END IF;
    
    -- Check and rename startDate to start_date
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'startDate') THEN
        ALTER TABLE courses RENAME COLUMN "startDate" TO start_date;
        RAISE NOTICE 'Renamed startDate to start_date';
    END IF;
    
    -- Check and rename endDate to end_date
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'endDate') THEN
        ALTER TABLE courses RENAME COLUMN "endDate" TO end_date;
        RAISE NOTICE 'Renamed endDate to end_date';
    END IF;
    
    -- Check and rename createdAt to created_at
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'createdAt') THEN
        ALTER TABLE courses RENAME COLUMN "createdAt" TO created_at;
        RAISE NOTICE 'Renamed createdAt to created_at';
    END IF;
    
    -- Check and rename updatedAt to updated_at
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'updatedAt') THEN
        ALTER TABLE courses RENAME COLUMN "updatedAt" TO updated_at;
        RAISE NOTICE 'Renamed updatedAt to updated_at';
    END IF;
    
    -- Check and rename courseCode to code
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'courseCode') THEN
        ALTER TABLE courses RENAME COLUMN "courseCode" TO code;
        RAISE NOTICE 'Renamed courseCode to code';
    END IF;
    
    -- Check and rename courseName to title
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'courseName') THEN
        ALTER TABLE courses RENAME COLUMN "courseName" TO title;
        RAISE NOTICE 'Renamed courseName to title';
    END IF;
    
    -- Check and rename instructorId to lecturer_id
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'instructorId') THEN
        ALTER TABLE courses RENAME COLUMN "instructorId" TO lecturer_id;
        RAISE NOTICE 'Renamed instructorId to lecturer_id';
    END IF;
    
    -- Check and rename maxStudents to capacity
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'maxStudents') THEN
        ALTER TABLE courses RENAME COLUMN "maxStudents" TO capacity;
        RAISE NOTICE 'Renamed maxStudents to capacity';
    END IF;
    
END $$;

-- 3. Add missing columns if they don't exist
-- Add is_active column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'is_active') THEN
        ALTER TABLE courses ADD COLUMN is_active BOOLEAN DEFAULT true;
        RAISE NOTICE 'Added is_active column';
    END IF;
END $$;

-- Add is_published column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'is_published') THEN
        ALTER TABLE courses ADD COLUMN is_published BOOLEAN DEFAULT false;
        RAISE NOTICE 'Added is_published column';
    END IF;
END $$;

-- Add start_date column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'start_date') THEN
        ALTER TABLE courses ADD COLUMN start_date DATE;
        RAISE NOTICE 'Added start_date column';
    END IF;
END $$;

-- Add end_date column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'end_date') THEN
        ALTER TABLE courses ADD COLUMN end_date DATE;
        RAISE NOTICE 'Added end_date column';
    END IF;
END $$;

-- Add created_at column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'created_at') THEN
        ALTER TABLE courses ADD COLUMN created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
        RAISE NOTICE 'Added created_at column';
    END IF;
END $$;

-- Add updated_at column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'courses' AND column_name = 'updated_at') THEN
        ALTER TABLE courses ADD COLUMN updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
        RAISE NOTICE 'Added updated_at column';
    END IF;
END $$;

-- 4. Check final table structure
SELECT 
    column_name, 
    data_type, 
    is_nullable, 
    column_default
FROM information_schema.columns 
WHERE table_name = 'courses' 
ORDER BY ordinal_position;

-- 5. Test insert to verify everything works
-- (This will only work if you have a users table with at least one lecturer)
-- INSERT INTO courses (title, code, description, lecturer_id, capacity, credits, duration, schedule, room, is_active, is_published, start_date, end_date) 
-- VALUES ('Test Course', 'TEST101', 'Test Description', 'your-user-id-here', 50, 3, '16 weeks', 'Mon 10:00 AM', 'Room 101', true, false, CURRENT_DATE, CURRENT_DATE + INTERVAL '16 weeks')
-- ON CONFLICT (code) DO NOTHING;
