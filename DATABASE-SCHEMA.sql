-- PHASE 2 DATABASE SCHEMA
-- Run this in Supabase SQL Editor to add OAuth and webhook support

-- 1. Add OAuth columns to agents table
ALTER TABLE agents 
  ADD COLUMN IF NOT EXISTS platform_connection_id UUID,
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT false;

-- 2. Create platform_connections table (stores OAuth tokens)
CREATE TABLE IF NOT EXISTS platform_connections (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  platform TEXT NOT NULL, -- 'instagram', 'facebook', 'whatsapp'
  platform_user_id TEXT NOT NULL,
  platform_username TEXT,
  access_token TEXT NOT NULL,
  token_type TEXT DEFAULT 'bearer',
  expires_at TIMESTAMP WITH TIME ZONE,
  scopes TEXT[],
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, platform, platform_user_id)
);

-- Enable RLS
ALTER TABLE platform_connections ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own connections" 
  ON platform_connections FOR SELECT 
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own connections" 
  ON platform_connections FOR INSERT 
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own connections" 
  ON platform_connections FOR UPDATE 
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own connections" 
  ON platform_connections FOR DELETE 
  USING (auth.uid() = user_id);

-- 3. Update conversations table for webhook data
ALTER TABLE conversations 
  ADD COLUMN IF NOT EXISTS platform_conversation_id TEXT,
  ADD COLUMN IF NOT EXISTS last_message_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- 4. Update messages table for webhook metadata
ALTER TABLE messages 
  ADD COLUMN IF NOT EXISTS platform_message_id TEXT,
  ADD COLUMN IF NOT EXISTS sender_id TEXT,
  ADD COLUMN IF NOT EXISTS metadata JSONB;

-- 5. Create webhook_events table (for debugging/logging)
CREATE TABLE IF NOT EXISTS webhook_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  platform TEXT NOT NULL,
  event_type TEXT NOT NULL,
  payload JSONB NOT NULL,
  processed BOOLEAN DEFAULT false,
  error TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- No RLS on webhook_events (system table)

-- 6. Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_platform_connections_user_platform 
  ON platform_connections(user_id, platform);

CREATE INDEX IF NOT EXISTS idx_conversations_platform_id 
  ON conversations(platform_conversation_id);

CREATE INDEX IF NOT EXISTS idx_messages_platform_id 
  ON messages(platform_message_id);

CREATE INDEX IF NOT EXISTS idx_webhook_events_processed 
  ON webhook_events(processed, created_at);

-- Success message
SELECT 'Phase 2 database schema created successfully! ✅' as message;
