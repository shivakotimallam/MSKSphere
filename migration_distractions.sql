-- Migration: Distractions streak tracking
-- Execute this in the Supabase SQL Editor

CREATE TABLE IF NOT EXISTS distractions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  start_date DATE NOT NULL,
  target_days INTEGER NOT NULL CHECK (target_days > 0),
  note TEXT,
  streak_start_date DATE NOT NULL,
  completed_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE TABLE IF NOT EXISTS distraction_events (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  distraction_id UUID NOT NULL REFERENCES distractions(id) ON DELETE CASCADE,
  entry_date DATE NOT NULL,
  note TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  UNIQUE(distraction_id, entry_date)
);

CREATE INDEX IF NOT EXISTS idx_distractions_user_id ON distractions(user_id);
CREATE INDEX IF NOT EXISTS idx_distraction_events_user_id ON distraction_events(user_id);
CREATE INDEX IF NOT EXISTS idx_distraction_events_distraction_id ON distraction_events(distraction_id);
CREATE INDEX IF NOT EXISTS idx_distraction_events_entry_date ON distraction_events(entry_date);

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = timezone('utc'::text, now());
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

ALTER TABLE distractions ENABLE ROW LEVEL SECURITY;
ALTER TABLE distraction_events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own distractions" ON distractions;
CREATE POLICY "Users can view own distractions" ON distractions FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "Users can insert own distractions" ON distractions;
CREATE POLICY "Users can insert own distractions" ON distractions FOR INSERT WITH CHECK (auth.uid() = user_id);
DROP POLICY IF EXISTS "Users can update own distractions" ON distractions;
CREATE POLICY "Users can update own distractions" ON distractions FOR UPDATE USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "Users can delete own distractions" ON distractions;
CREATE POLICY "Users can delete own distractions" ON distractions FOR DELETE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view own distraction_events" ON distraction_events;
CREATE POLICY "Users can view own distraction_events" ON distraction_events FOR SELECT USING (auth.uid() = user_id);
DROP POLICY IF EXISTS "Users can insert own distraction_events" ON distraction_events;
CREATE POLICY "Users can insert own distraction_events" ON distraction_events FOR INSERT WITH CHECK (auth.uid() = user_id AND EXISTS (SELECT 1 FROM distractions d WHERE d.id = distraction_id AND d.user_id = auth.uid()));
DROP POLICY IF EXISTS "Users can update own distraction_events" ON distraction_events;
CREATE POLICY "Users can update own distraction_events" ON distraction_events FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id AND EXISTS (SELECT 1 FROM distractions d WHERE d.id = distraction_id AND d.user_id = auth.uid()));
DROP POLICY IF EXISTS "Users can delete own distraction_events" ON distraction_events;
CREATE POLICY "Users can delete own distraction_events" ON distraction_events FOR DELETE USING (auth.uid() = user_id);

DROP TRIGGER IF EXISTS update_distractions_updated_at ON distractions;
CREATE TRIGGER update_distractions_updated_at BEFORE UPDATE ON distractions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
