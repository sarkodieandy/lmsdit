# Chat Service Database Schema Fix

## Overview
This document outlines the fixes implemented to resolve the database schema mismatch issues in the chat service that were causing the error:

```
❌ [ChatService] Fetch conversations error: PostgrestException(message: column chat_conversations.student_id does not exist, code: 42703, details: Bad Request, hint: null)
```

## Problem Identified

### Database Schema Mismatch
The application was designed to work with two different database schemas:

1. **Expected Schema (CHAT_DATABASE_UPDATE.sql)**: 
   - `chat_conversations` table with direct `student_id` and `lecturer_id` columns
   - Direct relationship between users and conversations

2. **Actual Schema (complete_lms_database_setup_clean.sql)**:
   - `chat_conversations` table with `title`, `conversation_type`, `course_id` columns
   - `chat_participants` table to manage conversation membership
   - Many-to-many relationship between users and conversations

### Specific Issues
- ChatService was trying to query `chat_conversations.student_id` which doesn't exist
- Message model expected `attachment_url` but database had `file_url`
- Conversation creation logic didn't match the actual table structure

## Fixes Implemented

### 1. **Updated ChatService.fetchConversations()**
- **Before**: Queried `chat_conversations` table directly with `student_id` and `lecturer_id`
- **After**: Queries `chat_participants` table and joins with `chat_conversations`
- **Result**: Works with the current database schema

**Code Changes:**
```dart
// Before (causing error)
final studentConversations = await _supabase
    .from('chat_conversations')
    .select()
    .eq('student_id', userId);

// After (working with current schema)
final response = await _supabase
    .from('chat_participants')
    .select('''
      conversation_id,
      chat_conversations!inner(
        id, title, conversation_type, course_id, created_at, updated_at
      )
    ''')
    .eq('user_id', userId)
    .eq('is_active', true);
```

### 2. **Updated ChatService.createOrGetConversation()**
- **Before**: Created conversations with direct `student_id` and `lecturer_id` columns
- **After**: Creates conversation record and adds participants via `chat_participants` table
- **Result**: Properly works with the many-to-many relationship structure

**Code Changes:**
```dart
// Before
final response = await _supabase
    .from('chat_conversations')
    .insert({
      'student_id': participant1Id,
      'lecturer_id': participant2Id,
      'status': 'active',
    });

// After
final conversationResponse = await _supabase
    .from('chat_conversations')
    .insert({
      'title': '${participant1Name} & ${participant2Name}',
      'conversation_type': 'direct',
      'course_id': courseId,
    });

// Then add participants
await _supabase.from('chat_participants').insert([
  {'conversation_id': conversationId, 'user_id': participant1Id},
  {'conversation_id': conversationId, 'user_id': participant2Id},
]);
```

### 3. **Fixed Message Model Schema Mismatch**
- **Before**: Model expected `attachment_url` field
- **After**: Model uses `file_url` and `file_name` fields to match database
- **Result**: Proper data mapping between model and database

**Code Changes:**
```dart
// Before
final String? attachmentUrl;

// After
final String? fileUrl;
final String? fileName;

// Updated fromJson and toJson methods accordingly
```

### 4. **Enhanced Error Handling**
- Added try-catch blocks around conversation parsing
- Added fallback values for missing data
- Improved error logging for debugging

## Database Schema Details

### Current Working Schema
```sql
-- chat_conversations table
CREATE TABLE chat_conversations (
    id UUID PRIMARY KEY,
    title TEXT,
    conversation_type TEXT DEFAULT 'direct',
    course_id UUID,
    created_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE
);

-- chat_participants table
CREATE TABLE chat_participants (
    id UUID PRIMARY KEY,
    conversation_id UUID NOT NULL,
    user_id UUID NOT NULL,
    joined_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT true,
    FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id),
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- messages table
CREATE TABLE messages (
    id UUID PRIMARY KEY,
    conversation_id UUID NOT NULL,
    sender_id UUID NOT NULL,
    content TEXT NOT NULL,
    message_type TEXT DEFAULT 'text',
    file_url TEXT,
    file_name TEXT,
    is_read BOOLEAN DEFAULT false,
    sent_at TIMESTAMP WITH TIME ZONE
);
```

## Benefits of the Fix

### 1. **Eliminates Database Errors**
- No more "column does not exist" errors
- Proper schema alignment between code and database

### 2. **Improved Flexibility**
- Supports group conversations (not just student-lecturer pairs)
- Better course-based conversation organization
- Scalable participant management

### 3. **Better Data Integrity**
- Proper foreign key relationships
- Consistent data structure
- Better query performance with proper indexing

### 4. **Future-Proof Design**
- Schema supports more conversation types
- Easier to add new features like group chats
- Better separation of concerns

## Testing Recommendations

1. **Test Conversation Creation**: Verify new conversations are created properly
2. **Test Message Sending**: Ensure messages are stored with correct field names
3. **Test Conversation Fetching**: Verify user conversations load without errors
4. **Test File Attachments**: Ensure file uploads work with the new schema
5. **Test Error Scenarios**: Verify graceful handling of edge cases

## Files Modified

- `lib/services/chat_service.dart` - Updated to work with current database schema
- `lib/models/message_model.dart` - Fixed field name mismatches

## Summary

The chat service has been successfully updated to work with the current database schema. The fixes eliminate the database column errors and provide a more robust, flexible chat system that properly handles the many-to-many relationship between users and conversations.

The application should now be able to:
- Fetch user conversations without database errors
- Create new conversations with proper participant management
- Send and receive messages with correct field mapping
- Handle file attachments properly
- Scale to support more complex conversation types in the future
