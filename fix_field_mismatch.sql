-- Fix Field Mismatch in Users Table
-- This script resolves the field name differences between code and database

-- Check if avatar_url column exists, if not add it
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'avatar_url'
    ) THEN
        -- Add avatar_url column if it doesn't exist
        ALTER TABLE users ADD COLUMN avatar_url TEXT;
        RAISE NOTICE 'Added avatar_url column to users table';
    ELSE
        RAISE NOTICE 'avatar_url column already exists in users table';
    END IF;
END $$;

-- Check if name column exists, if not add it
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'name'
    ) THEN
        -- Add name column if it doesn't exist
        ALTER TABLE users ADD COLUMN name TEXT;
        RAISE NOTICE 'Added name column to users table';
    ELSE
        RAISE NOTICE 'name column already exists in users table';
    END IF;
END $$;

-- Check if department column exists, if not add it
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'department'
    ) THEN
        -- Add department column if it doesn't exist
        ALTER TABLE users ADD COLUMN department TEXT;
        RAISE NOTICE 'Added department column to users table';
    ELSE
        RAISE NOTICE 'department column already exists in users table';
    END IF;
END $$;

-- Check if student_id column exists, if not add it
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'student_id'
    ) THEN
        -- Add student_id column if it doesn't exist
        ALTER TABLE users ADD COLUMN student_id TEXT UNIQUE;
        RAISE NOTICE 'Added student_id column to users table';
    ELSE
        RAISE NOTICE 'student_id column already exists in users table';
    END IF;
END $$;

-- Check if lecturer_id column exists, if not add it
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'lecturer_id'
    ) THEN
        -- Add lecturer_id column if it doesn't exist
        ALTER TABLE users ADD COLUMN lecturer_id TEXT UNIQUE;
        RAISE NOTICE 'Added lecturer_id column to users table';
    ELSE
        RAISE NOTICE 'lecturer_id column already exists in users table';
    END IF;
END $$;

-- Copy data from profile_picture_url to avatar_url if both exist
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'profile_picture_url'
    ) AND EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'avatar_url'
    ) THEN
        UPDATE users 
        SET avatar_url = profile_picture_url 
        WHERE profile_picture_url IS NOT NULL AND (avatar_url IS NULL OR avatar_url = '');
        RAISE NOTICE 'Copied profile_picture_url data to avatar_url';
    END IF;
END $$;

-- Copy data from full_name to name if both exist
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'full_name'
    ) AND EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' AND column_name = 'name'
    ) THEN
        UPDATE users 
        SET name = full_name 
        WHERE full_name IS NOT NULL AND (name IS NULL OR name = '');
        RAISE NOTICE 'Copied full_name data to name';
    END IF;
END $$;

-- Verify the fix
SELECT 
    column_name, 
    data_type, 
    is_nullable
FROM information_schema.columns 
WHERE table_name = 'users' 
ORDER BY ordinal_position;
