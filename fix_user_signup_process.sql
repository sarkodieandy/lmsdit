-- Fix User Signup Process Script
-- This script ensures proper user profile creation and handles signup edge cases

-- 1. First, check what columns actually exist in the users table
SELECT 
    column_name, 
    data_type, 
    is_nullable,
    column_default
FROM information_schema.columns 
WHERE table_name = 'users' 
ORDER BY ordinal_position;

-- 2. Ensure all required columns exist with proper constraints
DO $$
BEGIN
    -- Add avatar_url if missing
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'avatar_url') THEN
        ALTER TABLE users ADD COLUMN avatar_url TEXT;
        RAISE NOTICE 'Added avatar_url column';
    END IF;
    
    -- Add name if missing (for backward compatibility)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'name') THEN
        ALTER TABLE users ADD COLUMN name TEXT;
        RAISE NOTICE 'Added name column';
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

-- 3. Create missing user profiles from auth.users (handle both name and full_name)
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
ON CONFLICT (id) DO NOTHING;

-- 4. Update existing users with missing data from auth metadata
UPDATE public.users 
SET 
    full_name = COALESCE(
        users.full_name,
        users.name,
        auth_users.raw_user_meta_data->>'full_name',
        auth_users.raw_user_meta_data->>'name',
        'Unknown User'
    ),
    name = COALESCE(
        users.name,
        users.full_name,
        auth_users.raw_user_meta_data->>'name',
        auth_users.raw_user_meta_data->>'full_name',
        'Unknown User'
    ),
    role = COALESCE(users.role, auth_users.raw_user_meta_data->>'role', 'student'),
    profile_picture_url = COALESCE(users.profile_picture_url, auth_users.raw_user_meta_data->>'profile_picture_url'),
    avatar_url = COALESCE(users.avatar_url, auth_users.raw_user_meta_data->>'avatar_url'),
    department = COALESCE(users.department, auth_users.raw_user_meta_data->>'department'),
    student_id = COALESCE(users.student_id, auth_users.raw_user_meta_data->>'student_id'),
    lecturer_id = COALESCE(users.lecturer_id, auth_users.raw_user_meta_data->>'lecturer_id'),
    updated_at = NOW()
FROM auth.users auth_users
WHERE users.id = auth_users.id;

-- 5. Verify the fix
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
WHERE (full_name IS NOT NULL OR name IS NOT NULL) AND role IS NOT NULL;

-- 6. Show sample of fixed users
SELECT 
    id,
    email,
    full_name,
    name,
    role,
    department,
    created_at
FROM public.users 
ORDER BY created_at DESC 
LIMIT 5;
