-- Complete Fix for Auth Signup Process
-- This script fixes all database issues and ensures proper user creation

-- 1. First, check what columns actually exist
SELECT 'Current users table structure:' as info;
SELECT 
    column_name, 
    data_type, 
    is_nullable,
    column_default
FROM information_schema.columns 
WHERE table_name = 'users' 
ORDER BY ordinal_position;

-- 2. Ensure all required columns exist with correct names
DO $$
BEGIN
    -- Add full_name if missing (required for NOT NULL constraint)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'full_name') THEN
        ALTER TABLE users ADD COLUMN full_name TEXT NOT NULL DEFAULT 'Unknown User';
        RAISE NOTICE 'Added full_name column with NOT NULL constraint';
    END IF;
    
    -- Add name if missing (for backward compatibility)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'name') THEN
        ALTER TABLE users ADD COLUMN name TEXT;
        RAISE NOTICE 'Added name column for backward compatibility';
    END IF;
    
    -- Add avatar_url if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'avatar_url') THEN
        ALTER TABLE users ADD COLUMN avatar_url TEXT;
        RAISE NOTICE 'Added avatar_url column';
    END IF;
    
    -- Add profile_picture_url if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'profile_picture_url') THEN
        ALTER TABLE users ADD COLUMN profile_picture_url TEXT;
        RAISE NOTICE 'Added profile_picture_url column';
    END IF;
    
    -- Add department if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'department') THEN
        ALTER TABLE users ADD COLUMN department TEXT;
        RAISE NOTICE 'Added department column';
    END IF;
    
    -- Add student_id if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'student_id') THEN
        ALTER TABLE users ADD COLUMN student_id TEXT UNIQUE;
        RAISE NOTICE 'Added student_id column';
    END IF;
    
    -- Add lecturer_id if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'lecturer_id') THEN
        ALTER TABLE users ADD COLUMN lecturer_id TEXT UNIQUE;
        RAISE NOTICE 'Added lecturer_id column';
    END IF;
END $$;

-- 3. Create missing user profiles from auth.users
INSERT INTO public.users (
    id,
    email,
    full_name,
    name,
    role,
    profile_picture_url,
    avatar_url,
    department,
    student_id,
    lecturer_id,
    created_at,
    updated_at
)
SELECT 
    au.id,
    au.email,
    COALESCE(
        au.raw_user_meta_data->>'full_name',
        au.raw_user_meta_data->>'name',
        'Unknown User'
    ) as full_name,
    COALESCE(
        au.raw_user_meta_data->>'name',
        au.raw_user_meta_data->>'full_name',
        'Unknown User'
    ) as name,
    COALESCE(au.raw_user_meta_data->>'role', 'student') as role,
    au.raw_user_meta_data->>'profile_picture_url' as profile_picture_url,
    au.raw_user_meta_data->>'avatar_url' as avatar_url,
    au.raw_user_meta_data->>'department' as department,
    au.raw_user_meta_data->>'student_id' as student_id,
    au.raw_user_meta_data->>'lecturer_id' as lecturer_id,
    au.created_at,
    au.updated_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
ON CONFLICT (id) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    name = EXCLUDED.name,
    updated_at = NOW();

-- 4. Update existing users with missing data
UPDATE public.users 
SET 
    full_name = COALESCE(
        users.full_name,
        users.name,
        'Unknown User'
    ),
    name = COALESCE(
        users.name,
        users.full_name,
        'Unknown User'
    ),
    updated_at = NOW()
WHERE full_name IS NULL OR name IS NULL;

-- 5. Verify the fix
SELECT 'Database fix completed. Current status:' as info;
SELECT 
    'Total users in auth.users' as description,
    COUNT(*) as count
FROM auth.users
UNION ALL
SELECT 
    'Total users in public.users' as description,
    COUNT(*) as count
FROM public.users
UNION ALL
SELECT 
    'Users with complete profiles' as description,
    COUNT(*) as count
FROM public.users 
WHERE full_name IS NOT NULL AND role IS NOT NULL;

-- 6. Show sample of fixed users
SELECT 
    id,
    email,
    full_name,
    name,
    role,
    created_at
FROM public.users 
ORDER BY created_at DESC 
LIMIT 5;
