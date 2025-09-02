-- Fix Orphaned Users Script
-- This script creates user profiles for users that exist in auth.users but not in public.users

-- First, let's see what users exist in auth but not in public.users
SELECT 
    au.id,
    au.email,
    au.created_at as auth_created_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
ORDER BY au.created_at DESC;

-- Create missing user profiles
INSERT INTO public.users (
    id,
    email,
    name,
    role,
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
    COALESCE(au.raw_user_meta_data->>'full_name', au.raw_user_meta_data->>'name', 'Unknown User') as name,
    COALESCE(au.raw_user_meta_data->>'role', 'student') as role,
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

-- Verify the fix
SELECT 
    'Users in auth.users' as table_name,
    COUNT(*) as count
FROM auth.users
UNION ALL
SELECT 
    'Users in public.users' as table_name,
    COUNT(*) as count
FROM public.users;

-- Show the newly created profiles
SELECT 
    id,
    email,
    name,
    role,
    created_at
FROM public.users 
ORDER BY created_at DESC 
LIMIT 10;
