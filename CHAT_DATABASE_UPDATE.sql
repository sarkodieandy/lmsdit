-- =====================================================
-- CHAT DATABASE UPDATE SCRIPT
-- Updates the chat system to support the new user-based chat functionality
-- =====================================================

-- =====================================================
-- 1. DROP EXISTING CHAT TABLES (if they exist)
-- =====================================================

-- Drop existing chat tables in reverse dependency order
DROP TABLE IF EXISTS messages CASCADE;
DROP TABLE IF EXISTS chat_conversations CASCADE;

-- =====================================================
-- 2. CREATE UPDATED CHAT TABLES
-- =====================================================

-- Create chat_conversations table with new structure
CREATE TABLE IF NOT EXISTS chat_conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    student_id UUID NOT NULL,
    lecturer_id UUID NOT NULL,
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'archived', 'blocked')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create messages table with new structure
CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL,
    sender_id UUID NOT NULL,
    content TEXT NOT NULL,
    message_type VARCHAR(20) DEFAULT 'text' CHECK (message_type IN ('text', 'file', 'image', 'document')),
    file_url TEXT,
    file_name TEXT,
    file_size BIGINT,
    is_read BOOLEAN DEFAULT FALSE,
    sent_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    read_at TIMESTAMP WITH TIME ZONE
);

-- =====================================================
-- 3. CREATE INDEXES FOR PERFORMANCE
-- =====================================================

-- Indexes for chat_conversations
CREATE INDEX IF NOT EXISTS idx_chat_conversations_student_id ON chat_conversations(student_id);
CREATE INDEX IF NOT EXISTS idx_chat_conversations_lecturer_id ON chat_conversations(lecturer_id);
CREATE INDEX IF NOT EXISTS idx_chat_conversations_status ON chat_conversations(status);
CREATE INDEX IF NOT EXISTS idx_chat_conversations_updated_at ON chat_conversations(updated_at);

-- Indexes for messages
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_messages_sent_at ON messages(sent_at);
CREATE INDEX IF NOT EXISTS idx_messages_is_read ON messages(is_read);

-- Composite indexes for common queries
CREATE INDEX IF NOT EXISTS idx_chat_conversations_student_lecturer ON chat_conversations(student_id, lecturer_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_sent ON messages(conversation_id, sent_at);

-- =====================================================
-- 4. ADD FOREIGN KEY CONSTRAINTS
-- =====================================================

-- Add foreign key constraints for chat_conversations
ALTER TABLE chat_conversations 
ADD CONSTRAINT fk_chat_conversations_student_id 
FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE;

ALTER TABLE chat_conversations 
ADD CONSTRAINT fk_chat_conversations_lecturer_id 
FOREIGN KEY (lecturer_id) REFERENCES users(id) ON DELETE CASCADE;

-- Add foreign key constraints for messages
ALTER TABLE messages 
ADD CONSTRAINT fk_messages_conversation_id 
FOREIGN KEY (conversation_id) REFERENCES chat_conversations(id) ON DELETE CASCADE;

ALTER TABLE messages 
ADD CONSTRAINT fk_messages_sender_id 
FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE;

-- =====================================================
-- 5. CREATE RLS POLICIES FOR SECURITY
-- =====================================================

-- Enable RLS on chat tables
ALTER TABLE chat_conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- RLS Policies for chat_conversations
-- Students can only see conversations where they are the student
CREATE POLICY "Students can view their own conversations" ON chat_conversations
    FOR SELECT USING (auth.uid() = student_id);

-- Lecturers can only see conversations where they are the lecturer
CREATE POLICY "Lecturers can view their own conversations" ON chat_conversations
    FOR SELECT USING (auth.uid() = lecturer_id);

-- Users can insert conversations (will be validated by application logic)
CREATE POLICY "Users can create conversations" ON chat_conversations
    FOR INSERT WITH CHECK (auth.uid() IN (student_id, lecturer_id));

-- Users can update conversations they participate in
CREATE POLICY "Users can update their conversations" ON chat_conversations
    FOR UPDATE USING (auth.uid() IN (student_id, lecturer_id));

-- RLS Policies for messages
-- Users can only see messages in conversations they participate in
CREATE POLICY "Users can view messages in their conversations" ON messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM chat_conversations 
            WHERE id = conversation_id 
            AND (student_id = auth.uid() OR lecturer_id = auth.uid())
        )
    );

-- Users can only send messages in conversations they participate in
CREATE POLICY "Users can send messages in their conversations" ON messages
    FOR INSERT WITH CHECK (
        sender_id = auth.uid() AND
        EXISTS (
            SELECT 1 FROM chat_conversations 
            WHERE id = conversation_id 
            AND (student_id = auth.uid() OR lecturer_id = auth.uid())
        )
    );

-- Users can update their own messages
CREATE POLICY "Users can update their own messages" ON messages
    FOR UPDATE USING (sender_id = auth.uid());

-- =====================================================
-- 6. CREATE FUNCTIONS FOR CHAT OPERATIONS
-- =====================================================

-- Function to get or create a conversation between two users
CREATE OR REPLACE FUNCTION get_or_create_conversation(
    p_student_id UUID,
    p_lecturer_id UUID
) RETURNS UUID AS $$
DECLARE
    v_conversation_id UUID;
BEGIN
    -- Check if conversation already exists
    SELECT id INTO v_conversation_id
    FROM chat_conversations
    WHERE student_id = p_student_id AND lecturer_id = p_lecturer_id
    AND status = 'active';
    
    -- If conversation exists, return it
    IF v_conversation_id IS NOT NULL THEN
        RETURN v_conversation_id;
    END IF;
    
    -- Create new conversation
    INSERT INTO chat_conversations (student_id, lecturer_id, status)
    VALUES (p_student_id, p_lecturer_id, 'active')
    RETURNING id INTO v_conversation_id;
    
    RETURN v_conversation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to mark conversation as read
CREATE OR REPLACE FUNCTION mark_conversation_as_read(
    p_conversation_id UUID,
    p_user_id UUID
) RETURNS VOID AS $$
BEGIN
    -- Mark all messages in the conversation as read for the user
    UPDATE messages 
    SET is_read = TRUE, read_at = NOW()
    WHERE conversation_id = p_conversation_id 
    AND sender_id != p_user_id
    AND is_read = FALSE;
    
    -- Update conversation updated_at timestamp
    UPDATE chat_conversations 
    SET updated_at = NOW()
    WHERE id = p_conversation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get unread message count for a user
CREATE OR REPLACE FUNCTION get_unread_message_count(p_user_id UUID)
RETURNS TABLE(conversation_id UUID, unread_count BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        cc.id as conversation_id,
        COUNT(m.id) as unread_count
    FROM chat_conversations cc
    LEFT JOIN messages m ON cc.id = m.conversation_id 
        AND m.sender_id != p_user_id 
        AND m.is_read = FALSE
    WHERE (cc.student_id = p_user_id OR cc.lecturer_id = p_user_id)
        AND cc.status = 'active'
    GROUP BY cc.id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 7. CREATE TRIGGERS FOR AUTOMATIC UPDATES
-- =====================================================

-- Trigger to update updated_at timestamp on chat_conversations
CREATE OR REPLACE FUNCTION update_chat_conversation_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_chat_conversation_updated_at
    BEFORE UPDATE ON chat_conversations
    FOR EACH ROW
    EXECUTE FUNCTION update_chat_conversation_updated_at();

-- Trigger to update conversation updated_at when new message is sent
CREATE OR REPLACE FUNCTION update_conversation_on_message()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE chat_conversations 
    SET updated_at = NOW()
    WHERE id = NEW.conversation_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_conversation_on_message
    AFTER INSERT ON messages
    FOR EACH ROW
    EXECUTE FUNCTION update_conversation_on_message();

-- =====================================================
-- 8. CREATE VIEWS FOR COMMON QUERIES
-- =====================================================

-- View for conversation summaries with last message info
CREATE OR REPLACE VIEW conversation_summaries AS
SELECT 
    cc.id,
    cc.student_id,
    cc.lecturer_id,
    cc.status,
    cc.created_at,
    cc.updated_at,
    s.name as student_name,
    s.email as student_email,
    l.name as lecturer_name,
    l.email as lecturer_email,
    last_msg.content as last_message_content,
    last_msg.sent_at as last_message_time,
    last_msg.sender_id as last_message_sender_id,
    unread.unread_count
FROM chat_conversations cc
JOIN users s ON cc.student_id = s.id
JOIN users l ON cc.lecturer_id = l.id
LEFT JOIN LATERAL (
    SELECT content, sent_at, sender_id
    FROM messages 
    WHERE conversation_id = cc.id 
    ORDER BY sent_at DESC 
    LIMIT 1
) last_msg ON true
LEFT JOIN LATERAL (
    SELECT COUNT(*) as unread_count
    FROM messages 
    WHERE conversation_id = cc.id 
    AND is_read = FALSE
) unread ON true
WHERE cc.status = 'active';

-- =====================================================
-- 9. INSERT SAMPLE DATA (OPTIONAL - FOR TESTING)
-- =====================================================

-- Note: This section is optional and only for testing purposes
-- Remove in production or comment out

/*
-- Sample conversation (uncomment to test)
INSERT INTO chat_conversations (student_id, lecturer_id, status)
SELECT 
    (SELECT id FROM users WHERE role = 'student' LIMIT 1),
    (SELECT id FROM users WHERE role = 'lecturer' LIMIT 1),
    'active'
WHERE EXISTS (SELECT 1 FROM users WHERE role = 'student')
AND EXISTS (SELECT 1 FROM users WHERE role = 'lecturer');

-- Sample message (uncomment to test)
INSERT INTO messages (conversation_id, sender_id, content, message_type)
SELECT 
    (SELECT id FROM chat_conversations LIMIT 1),
    (SELECT id FROM users WHERE role = 'lecturer' LIMIT 1),
    'Welcome to the course! How can I help you today?',
    'text'
WHERE EXISTS (SELECT 1 FROM chat_conversations)
AND EXISTS (SELECT 1 FROM users WHERE role = 'lecturer');
*/

-- =====================================================
-- 10. VERIFICATION QUERIES
-- =====================================================

-- Verify tables were created
SELECT 'chat_conversations' as table_name, COUNT(*) as row_count FROM chat_conversations
UNION ALL
SELECT 'messages' as table_name, COUNT(*) as row_count FROM messages;

-- Verify indexes were created
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename IN ('chat_conversations', 'messages')
ORDER BY tablename, indexname;

-- Verify RLS policies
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
WHERE tablename IN ('chat_conversations', 'messages')
ORDER BY tablename, policyname;

-- =====================================================
-- SCRIPT COMPLETED SUCCESSFULLY
-- =====================================================

-- The chat database has been updated with:
-- ✅ New table structure for user-based conversations
-- ✅ Proper foreign key relationships
-- ✅ Row Level Security (RLS) policies
-- ✅ Performance indexes
-- ✅ Helper functions for common operations
-- ✅ Automatic timestamp updates
-- ✅ Views for easy querying
-- ✅ Sample data insertion (optional)

-- Next steps:
-- 1. Run this script in your Supabase SQL editor
-- 2. Test the new chat functionality in your Flutter app
-- 3. Verify that users can see appropriate chat lists based on their role
