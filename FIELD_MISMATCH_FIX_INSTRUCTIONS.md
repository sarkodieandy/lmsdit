# 🔧 Fix Field Mismatch Error

## ❌ **Error Description**
```
❌ [AuthService] Signup error: PostgrestException(message: Could not find the 'avatar_url' column of 'users' in the schema cache, code: PGRST204, details: Bad Request, hint: null)
❌ [AuthService] Signup error: PostgrestException(message: Could not find the 'department' column of 'users' in the schema cache, code: PGRST204, details: Bad Request, hint: null)
```

## 🎯 **Root Cause**
The database schema is missing several columns that the Flutter code expects:
- `avatar_url` (code expects this, database has `profile_picture_url`)
- `name` (code expects this, database has `full_name`)
- `department` (completely missing)
- `student_id` (completely missing)
- `lecturer_id` (completely missing)

## 🛠️ **Solution**

### **Step 1: Run the Fix Script**
1. Go to your **Supabase Dashboard**
2. Navigate to **SQL Editor**
3. Copy and paste the contents of `fix_field_mismatch.sql`
4. Click **Run** to execute the script

### **Step 2: What the Script Does**
- ✅ Adds `avatar_url` column if it doesn't exist
- ✅ Adds `name` column if it doesn't exist  
- ✅ Adds `department` column if it doesn't exist
- ✅ Adds `student_id` column if it doesn't exist
- ✅ Adds `lecturer_id` column if it doesn't exist
- ✅ Copies data from `profile_picture_url` to `avatar_url`
- ✅ Copies data from `full_name` to `name`
- ✅ Maintains backward compatibility

### **Step 3: Verify the Fix**
After running the script, you should see:
- ✅ Success messages for each column addition
- ✅ A table showing all columns in the `users` table

## 🚀 **Result**
- Profile picture uploads will work correctly
- User signup will complete successfully
- All required user fields will be available
- Existing data is preserved
- Both field names are supported

## 📝 **Note**
This fix adds all missing columns and maintains compatibility with both the old and new database schemas, so your app will work regardless of which field names your database uses.
