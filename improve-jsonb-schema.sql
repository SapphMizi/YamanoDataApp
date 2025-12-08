-- JSONBフィールドの処理を改善するためのスキーマ更新

-- 1. JSONBフィールドの制約を追加
ALTER TABLE year_entries 
ADD CONSTRAINT check_musics_is_array 
CHECK (jsonb_typeof(musics::jsonb) = 'array');

ALTER TABLE year_entries 
ADD CONSTRAINT check_members_is_array 
CHECK (jsonb_typeof(members::jsonb) = 'array');

-- 2. JSONBフィールドの正規化を行うトリガー関数
CREATE OR REPLACE FUNCTION normalize_jsonb_fields()
RETURNS TRIGGER AS $$
BEGIN
  -- musicsフィールドの正規化
  IF NEW.musics IS NOT NULL THEN
    NEW.musics = (
      SELECT COALESCE(
        jsonb_agg(
          CASE 
            WHEN jsonb_typeof(item) = 'string' THEN
              -- 文字列の場合は、JSONとして解析
              item::jsonb
            ELSE
              -- オブジェクトの場合はそのまま
              item
          END
        ),
        '[]'::jsonb
      )
      FROM jsonb_array_elements(NEW.musics::jsonb) AS item
    );
  END IF;
  
  -- membersフィールドの正規化
  IF NEW.members IS NOT NULL THEN
    NEW.members = (
      SELECT COALESCE(
        jsonb_agg(
          CASE 
            WHEN jsonb_typeof(item) = 'string' THEN
              -- 文字列の場合は、JSONとして解析
              item::jsonb
            ELSE
              -- オブジェクトの場合はそのまま
              item
          END
        ),
        '[]'::jsonb
      )
      FROM jsonb_array_elements(NEW.members::jsonb) AS item
    );
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. トリガーを追加
DROP TRIGGER IF EXISTS normalize_jsonb_fields_trigger ON year_entries;

CREATE TRIGGER normalize_jsonb_fields_trigger
  BEFORE INSERT OR UPDATE ON year_entries
  FOR EACH ROW
  EXECUTE FUNCTION normalize_jsonb_fields();

-- 4. 既存データの一括修正
UPDATE year_entries 
SET musics = (
  SELECT COALESCE(
    jsonb_agg(
      CASE 
        WHEN jsonb_typeof(music_item) = 'string' THEN
          music_item::jsonb
        ELSE
          music_item
      END
    ),
    '[]'::jsonb
  )
  FROM jsonb_array_elements(musics::jsonb) AS music_item
)
WHERE musics IS NOT NULL 
  AND jsonb_typeof(musics::jsonb) = 'array'
  AND jsonb_array_length(musics::jsonb) > 0
  AND EXISTS (
    SELECT 1 FROM jsonb_array_elements(musics::jsonb) AS item 
    WHERE jsonb_typeof(item) = 'string'
  );

UPDATE year_entries 
SET members = (
  SELECT COALESCE(
    jsonb_agg(
      CASE 
        WHEN jsonb_typeof(member_item) = 'string' THEN
          member_item::jsonb
        ELSE
          member_item
      END
    ),
    '[]'::jsonb
  )
  FROM jsonb_array_elements(members::jsonb) AS member_item
)
WHERE members IS NOT NULL 
  AND jsonb_typeof(members::jsonb) = 'array'
  AND jsonb_array_length(members::jsonb) > 0
  AND EXISTS (
    SELECT 1 FROM jsonb_array_elements(members::jsonb) AS item 
    WHERE jsonb_typeof(item) = 'string'
  );
