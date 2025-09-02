-- Quick Fix for Orphaned User
-- This script fixes the specific user that exists in auth but not in public.users

-- First, let's see the problematic user
SELECT 
    au.id,
    au.email,
    au.raw_user_meta_data,
    au.created_at
FROM auth.users au
WHERE au.email = 'sarkodieandy01@gmail.com';

-- Now create the user profile in public.users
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
) VALUES (
    '5e05791e-9fe4-457a-96e2-5ece6127770d',
    'sarkodieandy01@gmail.com',
    'Unknown User',
    'Unknown User',
    'student',
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    '2025-08-27 23:09:10.301487+00',
    NOW()
) ON CONFLICT (id) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    name = EXCLUDED.name,
    updated_at = NOW();

-- Verify the fix
SELECT 
    'User profile created/updated' as status,
    id,
    email,
    full_name,
    name,
    role,
    created_at
FROM public.users 
WHERE email = 'sarkodieandy01@gmail.com';
