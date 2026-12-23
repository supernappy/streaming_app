-- Migration: Fix track_id type in track_likes table
-- Fixed (Dec 22, 2026): the original 005 assumed track_likes already existed,
-- so on a fresh database it failed with "relation track_likes does not exist"
-- (the boot code that creates the table declared track_id TEXT against the
-- INTEGER tracks.id, so the table could never be created either). This version
-- creates the table in its final shape when it is missing, converts a legacy
-- TEXT table when one is present, and passes through unchanged when the table
-- already has the correct INTEGER column.

-- 0. Create the table in its final shape if it does not exist yet
CREATE TABLE IF NOT EXISTS track_likes (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    track_id INTEGER NOT NULL REFERENCES tracks(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, track_id)
);

-- 1. Drop indexes and constraints on track_id
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'idx_track_likes_track_id') THEN
        EXECUTE 'DROP INDEX idx_track_likes_track_id';
    END IF;
END$$;

-- 2. Alter column type from text to integer
-- (a no-op conversion when the column is already INTEGER)
ALTER TABLE track_likes ALTER COLUMN track_id DROP NOT NULL;
ALTER TABLE track_likes ALTER COLUMN track_id TYPE INTEGER USING track_id::integer;
ALTER TABLE track_likes ALTER COLUMN track_id SET NOT NULL;

-- 3. Add foreign key constraint, only if track_id has none yet
-- (a table created by step 0 or by the boot code already carries one)
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint c
        JOIN pg_attribute a
          ON a.attrelid = c.conrelid AND a.attnum = ANY (c.conkey)
        WHERE c.conrelid = 'track_likes'::regclass
          AND c.contype = 'f'
          AND a.attname = 'track_id'
    ) THEN
        EXECUTE 'ALTER TABLE track_likes ADD CONSTRAINT fk_track_likes_track_id FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE';
    END IF;
END$$;

-- 4. Recreate index
CREATE INDEX IF NOT EXISTS idx_track_likes_track_id ON track_likes(track_id);
