# 🚨 Database Relationship Fix Instructions

## Problem Identified
Your Supabase database has **duplicate foreign key relationships** between the `assignments` and `courses` tables, causing these errors:

```
❌ Could not embed because more than one relationship was found for 'assignments' and 'courses'
❌ Could not find a relationship between 'submissions' and 'courses'
```

## 🔧 Solution Steps

### Step 1: Run the Database Fix Script
1. Go to your **Supabase Dashboard**
2. Navigate to **SQL Editor**
3. Copy and paste the entire contents of `fix_database_relationships.sql`
4. Click **Run** to execute the script

### Step 2: Create Storage Bucket
1. In Supabase Dashboard, go to **Storage → Buckets**
2. Create a new bucket named `submissions`
3. Set as **private** (not public)
4. Set file size limit to **20MB**
5. Allow file types: `pdf`, `doc`, `docx`, `txt`, `zip`, `rar`

### Step 3: Verify the Fix
1. Run the `test_database_relationships.sql` script
2. Check that all queries execute without errors
3. Verify the table structures are correct

## 📋 What the Fix Script Does

1. **Removes duplicate foreign key constraints** between assignments and courses
2. **Creates proper submissions table** with correct relationships
3. **Sets up Row Level Security (RLS)** policies for data protection
4. **Creates necessary indexes** for performance
5. **Establishes correct relationships**:
   - `assignments.course_id` → `courses.id`
   - `submissions.assignment_id` → `assignments.id`
   - `submissions.student_id` → `users.id`

## 🔍 Expected Results

After running the fix script, you should see:
- ✅ No more duplicate relationship errors
- ✅ Assignments can be fetched with course information
- ✅ Submissions can be created and managed
- ✅ Student assignment viewing works properly
- ✅ File uploads function correctly

## 🚀 Testing the Fix

1. **Restart your Flutter app**
2. **Navigate to Assignments tab** as a student
3. **Create an assignment** as a lecturer
4. **Submit a file** as a student
5. **Check that no more errors appear** in the console

## 📱 Features That Will Work After Fix

- ✅ Student assignment viewing
- ✅ Assignment detail screens
- ✅ File submission system
- ✅ Lecturer dashboard updates
- ✅ Course-assignment relationships
- ✅ Submission tracking

## 🆘 If Issues Persist

If you still see errors after running the fix script:

1. **Check the console output** for specific error messages
2. **Verify the submissions bucket** exists in Storage
3. **Ensure all SQL scripts** executed successfully
4. **Check table structures** using the test script

## 📞 Need Help?

The fix script includes comprehensive error handling and will show you exactly what's happening at each step. Follow the console output to identify any remaining issues.

---

**Run the fix script first, then test your app. The assignment submission system should work perfectly! 🎉**
